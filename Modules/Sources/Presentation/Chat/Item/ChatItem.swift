import WidgetLifecycle
import PresentationAPI
import UIKit
import Combine
import Screens
import DesignSystem

public final class ChatItem: UIViewController, WidgetItem {
    private let screen = ChatScreen()
    private var scope: ViewModelScope<ChatViewModel>?
    private var bindings = Set<AnyCancellable>()
    public var openHistory: (() -> Void)? { didSet { screen.onHistory = openHistory } }
    public var isNew: Bool { scope?.resolve().state.isNew ?? true }
    public override func loadView() { view = screen }

    // Keep the keyboard and transcript views mounted when switching between route scopes.
    public func bind(_ next: ViewModelScope<ChatViewModel>) {
        bindings.removeAll()
        scope = next
        let model = next.resolve()
        screen.onEdit = { [weak model] in model?.update($0) }
        screen.onAction = { [weak model] in model?.activate() }
        screen.onRetry = { [weak model] in model?.retry() }
        model.$state.sink { [weak self] state in
            self?.screen.display(ChatDisplay(
                title: state.title, draft: state.draft,
                isNew: state.isNew, waiting: state.status == .waiting, canRetry: state.status == .failed,
                error: state.error))
        }.store(in: &bindings)
        let id = model.state.id.uuidString
        model.$state.map(\.messages).removeDuplicates().sink { [weak self] messages in
            self?.screen.displayMessages(messages.map {
                MessageLine(id: $0.id.uuidString, text: $0.text, assistant: $0.role == .assistant)
            }, conversation: id)
        }.store(in: &bindings)
    }
}
