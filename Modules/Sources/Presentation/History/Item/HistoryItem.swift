import WidgetLifecycle
import PresentationAPI
import UIKit
import Combine
import Screens

public final class HistoryItem: UIViewController, WidgetItem {
    private let screen = HistoryScreen()
    private var scope: ViewModelScope<HistoryViewModel>?
    private var binding: AnyCancellable?
    public var close: (() -> Void)? { didSet { screen.onClose = close } }
    public var select: ((UUID?, String?) -> Void)?
    public override func loadView() { view = screen }
    public func bind(_ scope: ViewModelScope<HistoryViewModel>) {
        self.scope = scope
        let model = scope.resolve()
        binding = model.$state.sink { [weak self] state in
            self?.screen.display(state.rows.map {
                HistoryLine(id: $0.id, title: $0.title, preview: $0.preview, date: $0.updated)
            }, error: state.error)
        }
        screen.onSelect = { [weak self, weak model] id in
            self?.select?(id, model?.state.rows.first { $0.id == id }?.title)
        }
    }
}
