import Foundation
import Combine
import SQLite3
import ChatCore

public struct StoreError: Error, LocalizedError {
    let message: String
    public var errorDescription: String? { message }
}

// All access uses the same serial executor. Only publish after a committed transaction.
@MainActor
public final class ChatStore {
    private let db: OpaquePointer
    private let writes = PassthroughSubject<UUID, Never>()
    public var changes: AnyPublisher<UUID, Never> { writes.eraseToAnyPublisher() }

    public init(path: String) throws {
        var handle: OpaquePointer?
        let status = sqlite3_open(path, &handle)
        guard status == SQLITE_OK, let handle else {
            if let handle { sqlite3_close(handle) }
            throw StoreError(message: "Не удалось открыть историю.")
        }
        db = handle
        try execute("PRAGMA foreign_keys=ON")
        try execute("CREATE TABLE IF NOT EXISTS chats(id TEXT PRIMARY KEY, title TEXT NOT NULL, updated REAL NOT NULL)")
        try execute("""
            CREATE TABLE IF NOT EXISTS messages(
                seq INTEGER PRIMARY KEY, id TEXT UNIQUE NOT NULL, chat TEXT NOT NULL REFERENCES chats(id),
                role TEXT NOT NULL, body TEXT NOT NULL)
            """)
        try execute("CREATE INDEX IF NOT EXISTS conversation_order ON messages(chat, seq)")
    }

    deinit { sqlite3_close(db) }

    private func statement(_ sql: String, _ values: [String], _ read: (OpaquePointer) throws -> Void) throws {
        var pointer: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &pointer, nil) == SQLITE_OK, let pointer else { throw failure() }
        defer { sqlite3_finalize(pointer) }
        for (index, value) in values.enumerated() {
            let code = value.utf8CString.withUnsafeBufferPointer {
                sqlite3_bind_text(pointer, Int32(index + 1), $0.baseAddress, Int32($0.count - 1),
                                  unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            }
            guard code == SQLITE_OK else { throw failure() }
        }
        while true {
            switch sqlite3_step(pointer) {
            case SQLITE_ROW: try read(pointer)
            case SQLITE_DONE: return
            default: throw failure()
            }
        }
    }

    private func execute(_ sql: String, _ values: [String] = []) throws {
        try statement(sql, values) { _ in }
    }

    private func failure() -> StoreError { StoreError(message: String(cString: sqlite3_errmsg(db))) }

    private func string(_ row: OpaquePointer, _ column: Int32) -> String {
        guard let bytes = sqlite3_column_text(row, column) else { return "" }
        return String(decoding: UnsafeBufferPointer(start: bytes, count: Int(sqlite3_column_bytes(row, column))), as: UTF8.self)
    }

    public func history() throws -> [Conversation] {
        var result: [Conversation] = []
        try statement("""
            SELECT id,title,(SELECT substr(body,1,160) FROM messages WHERE chat=chats.id ORDER BY seq DESC LIMIT 1),updated
            FROM chats ORDER BY updated DESC,rowid DESC
            """, []) { row in
            guard let id = UUID(uuidString: string(row, 0)) else { throw failure() }
            result.append(Conversation(id: id, title: string(row, 1), preview: string(row, 2),
                                       updated: Date(timeIntervalSince1970: sqlite3_column_double(row, 3))))
        }
        return result
    }

    public func messages(in chat: UUID) throws -> [Message] {
        var result: [Message] = []
        try statement("SELECT id,role,body FROM messages WHERE chat=? ORDER BY seq", [chat.uuidString]) { row in
            guard let id = UUID(uuidString: string(row, 0)), let role = Role(rawValue: string(row, 1)) else { throw failure() }
            result.append(Message(id: id, role: role, text: string(row, 2)))
        }
        return result
    }

    public func append(_ message: Message, to chat: UUID, creating: Bool = false) throws {
        try execute("BEGIN IMMEDIATE")
        do {
            let now = String(Date().timeIntervalSince1970)
            if creating {
                let title = String(message.text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(64))
                try execute("INSERT INTO chats(id,title,updated) VALUES(?,?,?)", [chat.uuidString, title, now])
            }
            try execute("INSERT INTO messages(id,chat,role,body) VALUES(?,?,?,?)",
                        [message.id.uuidString, chat.uuidString, message.role.rawValue, message.text])
            try execute("UPDATE chats SET updated=? WHERE id=?", [now, chat.uuidString])
            try execute("COMMIT")
        } catch {
            try? execute("ROLLBACK")
            throw error
        }
        writes.send(chat)
    }
}
