import Foundation
import ChatCore

public struct DeepSeekClient {
    private let session: URLSession
    private let key: String
    public init(key: String, session: URLSession = .shared) {
        self.key = key
        self.session = session
    }

    private struct Turn: Codable { let role, content: String }
    private struct Request: Encodable { let model: String; let messages: [Turn] }
    private struct Reply: Decodable {
        struct Choice: Decodable { struct Body: Decodable { let content: String }; let message: Body }
        let choices: [Choice]
    }

    public func reply(to history: [Message]) async throws -> String {
        guard !key.isEmpty else { throw URLError(.userAuthenticationRequired) }
        var request = URLRequest(url: URL(string: "https://api.deepseek.com/chat/completions")!)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("Bearer " + key, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let instruction = Turn(role: "system", content: "Use Markdown when useful. Write inline math as $…$ and display math as $$…$$ on its own line.")
        let turns = [instruction] + history.map { Turn(role: $0.role.rawValue, content: $0.text) }
        request.httpBody = try JSONEncoder().encode(Request(model: "deepseek-flash", messages: turns))
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        guard let text = try JSONDecoder().decode(Reply.self, from: data).choices.first?.message.content,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw URLError(.cannotParseResponse) }
        return text
    }
}
