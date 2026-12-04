import PresentationAPI
import ChatCore
import ChatStorage
import Generation
import Combine
import Foundation

struct ChatUIState {
    var id: UUID
    var title: String
    var isNew: Bool
    var draft: String
    var messages: [Message] = []
    var status: ReplyStatus = .idle
    var error: String?
}

@MainActor
public final class ChatViewModel: MutableDraftProtocol {
    @Published private(set) var state: ChatUIState
    private let store: ChatStore
    private let generation: ChatGeneration
    private let draft: MutableDraftProtocolDelegate
    private var subscriptions = Set<AnyCancellable>()

    init(id: UUID, title: String?, store: ChatStore, generation: ChatGeneration, draft: MutableDraftProtocolDelegate) {
        self.store = store; self.generation = generation; self.draft = draft
        state = ChatUIState(id: id, title: title ?? "Новый чат", isNew: title == nil, draft: draft.value)
        draft.changes.sink { [weak self] change in self?.state.draft = change.new }.store(in: &subscriptions)
        store.changes.filter { $0 == id }.sink { [weak self] _ in self?.reload() }.store(in: &subscriptions)
        generation.changes.filter { $0 == id }.sink { [weak self] _ in self?.refreshStatus() }.store(in: &subscriptions)
        if title != nil { reload() }
        refreshStatus()
    }
    public var value: String { draft.value }
    public var changes: AnyPublisher<(old: String, new: String), Never> { draft.changes }
    public func update(_ text: String) { draft.update(text) }
    func activate() {
        let id = state.id
        if generation.status(id) == .waiting { generation.stop(id); return }
        let text = draft.value
        do {
            if try generation.send(text, in: id, creating: state.isNew) {
                if state.isNew {
                    state.title = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(64))
                    state.isNew = false
                }
                update("")
            }
        } catch { state.error = "Не удалось сохранить сообщение" }
    }
    func retry() { generation.retry(state.id) }
    private func reload() {
        do { state.messages = try store.messages(in: state.id) }
        catch { state.error = "Не удалось загрузить чат" }
    }
    private func refreshStatus() {
        state.status = generation.status(state.id)
        state.error = state.status == .failed ? "Не удалось получить ответ" : nil
    }
}
