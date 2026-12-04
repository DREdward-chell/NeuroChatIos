import ChatStorage
import Generation
import Foundation

@MainActor
public final class ChatViewModelFactory {
    private let store: ChatStore
    private let generation: ChatGeneration
    public init(store: ChatStore, generation: ChatGeneration) { self.store = store; self.generation = generation }
    public func create(id: UUID, title: String?, draft: MutableDraftProtocolDelegate) -> ChatViewModel {
        ChatViewModel(id: id, title: title, store: store, generation: generation, draft: draft)
    }
}
