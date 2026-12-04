import UIKit
import Presentation
import PresentationAPI
import DesignSystem

final class ChatCoordinator: UIViewController, UIGestureRecognizerDelegate {
    private let registry: WidgetRegistry
    private let chat: ChatItem
    private let history: HistoryItem
    private let shade = UIButton(type: .custom)
    private var current = UUID()
    private var newChatID: UUID
    private var isOpen = false
    private var progress: CGFloat = 0
    private var gestureOrigin: CGFloat = 0
    private var animator: UIViewPropertyAnimator?
    private var paneWidth: CGFloat { min(Style.panelMax, view.bounds.width * Style.panelFraction) }

    init(registry: WidgetRegistry) {
        self.registry = registry
        newChatID = current
        chat = registry.chatItems.create()
        history = registry.historyItems.create(in: registry.historyScope())
        super.init(nibName: nil, bundle: nil)
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        attach(chat)
        view.addSubview(shade)
        shade.backgroundColor = .black
        shade.accessibilityLabel = "Закрыть панель"
        shade.addAction(UIAction { [weak self] _ in self?.settle(false) }, for: .touchDown)
        attach(history)
        history.view.layer.shadowOpacity = 0.18
        history.view.layer.shadowRadius = 6
        history.view.layer.shadowOffset = CGSize(width: -2, height: 0)
        chat.openHistory = { [weak self] in self?.settle(true) }
        history.close = { [weak self] in self?.settle(false) }
        history.select = { [weak self] id, title in self?.select(id: id, title: title) }
        chat.bind(registry.chatScope(id: current, title: nil))
        let swipe = UIPanGestureRecognizer(target: self, action: #selector(pan(_:)))
        swipe.delegate = self
        view.addGestureRecognizer(swipe)
        apply(0)
    }
    private func attach(_ child: UIViewController) {
        addChild(child); view.addSubview(child.view); child.didMove(toParent: self)
    }
    private func select(id: UUID?, title: String?) {
        if current == newChatID && !chat.isNew { newChatID = UUID() }
        let destination = id ?? newChatID
        if destination != current {
            current = destination
            chat.bind(registry.chatScope(id: destination, title: title))
        }
        settle(false)
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        chat.view.frame = view.bounds
        shade.frame = view.bounds
        history.view.bounds.size = CGSize(width: paneWidth, height: view.bounds.height)
        history.view.center = CGPoint(x: view.bounds.width + paneWidth / 2, y: view.bounds.midY)
        if animator == nil { apply(progress) }
    }
    private func apply(_ value: CGFloat) {
        progress = min(1, max(0, value))
        history.view.transform = CGAffineTransform(translationX: -paneWidth * progress, y: 0)
        shade.alpha = 0.18 * progress
        shade.isUserInteractionEnabled = progress > 0
        chat.view.isUserInteractionEnabled = progress == 0 && animator == nil
        chat.view.accessibilityElementsHidden = !chat.view.isUserInteractionEnabled
        history.view.accessibilityElementsHidden = progress == 0
    }
    private func interrupt() {
        guard let animator else { return }
        let x = history.view.layer.presentation()?.affineTransform().tx ?? history.view.transform.tx
        animator.stopAnimation(true)
        self.animator = nil
        apply(-x / max(1, paneWidth))
    }
    private func settle(_ open: Bool) {
        interrupt()
        if open { view.endEditing(true) }
        isOpen = open
        let target: CGFloat = open ? 1 : 0
        guard !UIAccessibility.isReduceMotionEnabled else { apply(target); return }
        let motion = UIViewPropertyAnimator(duration: 0.24, curve: .easeOut) { self.apply(target) }
        animator = motion
        motion.addCompletion { [weak self] _ in
            self?.animator = nil
            self?.apply(target)
            UIAccessibility.post(notification: .screenChanged, argument: nil)
        }
        motion.startAnimation()
    }
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
        let v = pan.velocity(in: view)
        return abs(v.x) > abs(v.y) * 1.35 && (isOpen ? v.x > 0 : v.x < 0)
    }
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        guard let scroll = other.view as? UIScrollView else { return false }
        return other === scroll.panGestureRecognizer
    }
    @objc private func pan(_ sender: UIPanGestureRecognizer) {
        switch sender.state {
        case .began:
            interrupt(); gestureOrigin = progress; view.endEditing(true)
        case .changed:
            apply(gestureOrigin - sender.translation(in: view).x / max(1, paneWidth))
        case .ended:
            let projected = progress - sender.velocity(in: view).x * 0.14 / max(1, paneWidth)
            settle(projected > 0.5)
        case .cancelled, .failed: settle(isOpen)
        default: break
        }
    }
    override func accessibilityPerformEscape() -> Bool {
        guard isOpen else { return false }
        settle(false)
        return true
    }
    required init?(coder: NSCoder) { fatalError() }
}
