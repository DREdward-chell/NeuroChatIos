import Combine
import PresentationAPI

@MainActor
public final class MutableDraftProtocolDelegate: MutableDraftProtocol {
    public private(set) var value: String
    private let updates = PassthroughSubject<(old: String, new: String), Never>()
    public var changes: AnyPublisher<(old: String, new: String), Never> { updates.eraseToAnyPublisher() }

    public init(_ value: String) { self.value = value }
    public func update(_ text: String) {
        guard text != value else { return }
        let previous = value
        value = text
        updates.send((previous, text))
    }
}
