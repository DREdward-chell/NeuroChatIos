import PresentationAPI

@MainActor
public final class ChatItemFactory: WidgetItemFactory {
    public init() {}
    public func create() -> ChatItem { ChatItem() }
}
