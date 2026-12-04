import WidgetLifecycle
import PresentationAPI
import Foundation
import Presentation
import ChatStorage
import Generation

@MainActor
final class WidgetRegistry {
    private let chatModels: ChatViewModelFactory
    private let historyModels: HistoryViewModelFactory
    let chatItems = ChatItemFactory()
    let historyItems = HistoryItemFactory()
    private var drafts: [UUID: MutableDraftProtocolDelegate] = [:]
    init(store: ChatStore, generation: ChatGeneration) {
        chatModels = ChatViewModelFactory(store: store, generation: generation)
        historyModels = HistoryViewModelFactory(store: store)
    }
    func chatScope(id: UUID, title: String?) -> ViewModelScope<ChatViewModel> {
        drafts = drafts.filter { !$0.value.value.isEmpty }
        let draft = drafts[id] ?? MutableDraftProtocolDelegate("")
        drafts[id] = draft
        return ViewModelScope { [chatModels] in chatModels.create(id: id, title: title, draft: draft) }
    }
    func historyScope() -> ViewModelScope<HistoryViewModel> { ViewModelScope(historyModels.create) }
}
