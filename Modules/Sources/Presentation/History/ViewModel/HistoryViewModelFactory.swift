import ChatStorage

@MainActor
public final class HistoryViewModelFactory {
    private let store: ChatStore
    public init(store: ChatStore) { self.store = store }
    public func create() -> HistoryViewModel { HistoryViewModel(store: store) }
}
