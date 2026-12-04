import Foundation
import Combine
import ChatCore
import ChatStorage

public enum ReplyStatus { case idle, waiting, failed }

@MainActor
public final class ChatGeneration {
    public typealias Reply = ([Message]) async throws -> String
    private let store: ChatStore
    private let reply: Reply
    private var jobs: [UUID: Task<Void, Never>] = [:]
    private var statuses: [UUID: ReplyStatus] = [:]
    private let updates = PassthroughSubject<UUID, Never>()
    public var changes: AnyPublisher<UUID, Never> { updates.eraseToAnyPublisher() }

    public init(store: ChatStore, reply: @escaping Reply) { self.store = store; self.reply = reply }
    public func status(_ chat: UUID) -> ReplyStatus { statuses[chat] ?? .idle }

    @discardableResult
    public func send(_ text: String, in chat: UUID, creating: Bool) throws -> Bool {
        guard jobs[chat] == nil, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        try store.append(Message(role: .user, text: text), to: chat, creating: creating)
        start(chat)
        return true
    }

    public func stop(_ chat: UUID) {
        guard let job = jobs.removeValue(forKey: chat) else { return }
        job.cancel()
        update(chat, .idle)
    }

    public func retry(_ chat: UUID) {
        if status(chat) == .failed { start(chat) }
    }

    private func update(_ chat: UUID, _ state: ReplyStatus) {
        statuses[chat] = state == .idle ? nil : state
        updates.send(chat)
    }

    private func start(_ chat: UUID) {
        jobs[chat] = Task {
            do {
                try Task.checkCancellation()
                let answer = try await reply(store.messages(in: chat))
                try Task.checkCancellation()
                try store.append(Message(role: .assistant, text: answer), to: chat)
                jobs[chat] = nil
                update(chat, .idle)
            } catch {
                guard !Task.isCancelled else { return }
                jobs[chat] = nil
                update(chat, .failed)
            }
        }
        update(chat, .waiting)
    }
}
