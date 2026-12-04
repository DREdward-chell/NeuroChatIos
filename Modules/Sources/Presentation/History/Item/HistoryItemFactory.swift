import PresentationAPI

@MainActor
public final class HistoryItemFactory: WidgetItemFactory {
    public init() {}
    public func create() -> HistoryItem { HistoryItem() }
}
