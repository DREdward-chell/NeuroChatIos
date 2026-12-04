import Combine
import ChatCore
import ChatStorage

struct HistoryUIState {
    var rows: [Conversation] = []
    var error: String?
}

@MainActor
public final class HistoryViewModel {
    @Published private(set) var state = HistoryUIState()
    private let store: ChatStore
    private var binding: AnyCancellable?
    init(store: ChatStore) {
        self.store = store
        binding = store.changes.sink { [weak self] _ in self?.refresh() }
        refresh()
    }
    private func refresh() {
        do { state = HistoryUIState(rows: try store.history()) }
        catch { state = HistoryUIState(error: "Не удалось загрузить диалоги") }
    }
}
