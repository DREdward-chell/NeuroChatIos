import Foundation
import XCTest
import ChatCore
import ChatStorage
import DeepSeek
import Generation

@MainActor
private final class ReplyGate {
    var requests: [[Message]] = []
    private var answers: [CheckedContinuation<String, Error>] = []
    func reply(_ messages: [Message]) async throws -> String {
        requests.append(messages)
        return try await withCheckedThrowingContinuation { answers.append($0) }
    }
    func finish(_ index: Int, _ result: Result<String, Error>) { answers[index].resume(with: result) }
}

final class ConversationTests: XCTestCase {
    @MainActor
    func testAtomicCreationAndRecoveryAfterReopeningDatabase() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: path) }
        let first = Message(role: .user, text: "  **Вопрос**\n\\(x^2\\)")
        let chat = UUID(), invalid = UUID()
        do {
            let store = try ChatStore(path: path.path)
            try store.append(first, to: chat, creating: true)
            XCTAssertThrowsError(try store.append(first, to: invalid, creating: true))
            XCTAssertEqual(try store.history().map(\.id), [chat])
            XCTAssertEqual(try store.messages(in: invalid), [])
        }
        let reopened = try ChatStore(path: path.path)
        XCTAssertEqual(try reopened.messages(in: chat), [first])
        XCTAssertEqual(try reopened.history().first?.preview, first.text)
    }

    @MainActor
    private func waitFor(_ predicate: () -> Bool) async throws {
        for _ in 0..<200 {
            if predicate() { return }
            try await Task.sleep(nanoseconds: 5_000_000)
        }
        throw WaitFailure.timeout
    }
    private enum WaitFailure: Error { case timeout }

    @MainActor
    func testTwoChatsGenerateIndependentlyAndStoppedReplyCannotOverwriteRetry() async throws {
        let store = try ChatStore(path: ":memory:")
        let gate = ReplyGate()
        let service = ChatGeneration(store: store, reply: gate.reply)
        let a = UUID(), b = UUID()
        XCTAssertFalse(try service.send(" \n", in: a, creating: true))
        XCTAssertTrue(try service.send("Первый", in: a, creating: true))
        XCTAssertFalse(try service.send("Второй", in: a, creating: false))
        try await waitFor { gate.requests.count == 1 }
        XCTAssertTrue(try service.send("Другой чат", in: b, creating: true))
        try await waitFor { gate.requests.count == 2 }
        service.stop(a)
        XCTAssertEqual(service.status(a), .idle)
        XCTAssertEqual(service.status(b), .waiting)
        XCTAssertTrue(try service.send("Ещё", in: a, creating: false))
        try await waitFor { gate.requests.count == 3 }
        gate.finish(0, .success("Запоздалый ответ"))
        gate.finish(1, .success("Ответ B"))
        gate.finish(2, .failure(URLError(.timedOut)))
        try await waitFor { service.status(a) == .failed && service.status(b) == .idle }
        service.retry(a)
        try await waitFor { gate.requests.count == 4 }
        XCTAssertEqual(gate.requests[3].map(\.text), ["Первый", "Ещё"])
        gate.finish(3, .success("Ответ A"))
        try await waitFor { service.status(a) == .idle }
        XCTAssertEqual(try store.messages(in: a).map(\.text), ["Первый", "Ещё", "Ответ A"])
        XCTAssertEqual(try store.messages(in: b).map(\.text), ["Другой чат", "Ответ B"])
    }

    func testDeepSeekRequestAndResponse() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [DeepSeekStub.self]
        let client = DeepSeekClient(key: "test-token", session: URLSession(configuration: config))
        let response = try await client.reply(to: [Message(role: .user, text: "Вопрос"), Message(role: .assistant, text: "Ответ")])
        XCTAssertEqual(response, "**Готово**")
    }
}

private final class DeepSeekStub: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        XCTAssertEqual(request.url?.absoluteString, "https://api.deepseek.com/chat/completions")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")
        var data = request.httpBody ?? Data()
        if data.isEmpty, let stream = request.httpBodyStream {
            stream.open()
            defer { stream.close() }
            var buffer = [UInt8](repeating: 0, count: 4096)
            while true {
                let read = stream.read(&buffer, maxLength: buffer.count)
                guard read > 0 else { break }
                data.append(contentsOf: buffer.prefix(read))
            }
        }
        let payload = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        XCTAssertEqual(payload?["model"] as? String, "deepseek-flash")
        XCTAssertEqual((payload?["messages"] as? [[String: String]])?.compactMap { $0["role"] }, ["system", "user", "assistant"])
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(#"{"choices":[{"message":{"content":"**Готово**"}}]}"#.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}
