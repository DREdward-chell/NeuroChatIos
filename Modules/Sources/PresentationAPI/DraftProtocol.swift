import Combine

@MainActor
public protocol DraftProtocol: AnyObject {
    var value: String { get }
    var changes: AnyPublisher<(old: String, new: String), Never> { get }
}
@MainActor
public protocol MutableDraftProtocol: DraftProtocol { func update(_ text: String) }
