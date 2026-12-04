import UIKit
import DesignSystem

public struct ChatDisplay {
    public let title, draft: String
    public let isNew, waiting, canRetry: Bool
    public let error: String?
    public init(title: String, draft: String, isNew: Bool, waiting: Bool,
                canRetry: Bool, error: String?) {
        self.title = title; self.draft = draft; self.isNew = isNew
        self.waiting = waiting; self.canRetry = canRetry; self.error = error
    }
}

public final class ChatScreen: UIView {
    public var onEdit: ((String) -> Void)? { didSet { composer.onEdit = onEdit } }
    public var onAction: (() -> Void)? { didSet { composer.onAction = onAction } }
    public var onHistory: (() -> Void)?
    public var onRetry: (() -> Void)?
    private let title = Style.label(.headline)
    private let welcome = UIStackView()
    private let transcript = Transcript()
    private let header = GlassSurface()
    private let history = Style.button("list.bullet", label: "Открыть список диалогов")
    private let composer = Composer()
    private let notice = Style.label(.footnote, color: Style.secondary)
    private let retry = UIButton(type: .system)
    private let bottom = UIStackView()
    private var centered: NSLayoutConstraint!
    private var docked: NSLayoutConstraint!

    public override init(frame: CGRect) {
        super.init(frame: frame)
        fill(AmbientCanvas())
        let guide = safeAreaLayoutGuide
        let heading = Style.label(.title2)
        heading.text = "Новый чат"
        let mark = UIImageView(image: UIImage(systemName: "bubble.left.and.bubble.right.fill"))
        mark.contentMode = .scaleAspectFit
        mark.tintColor = Style.action
        mark.heightAnchor.constraint(equalToConstant: 40).isActive = true
        welcome.axis = .vertical
        welcome.alignment = .center
        welcome.spacing = Style.small
        welcome.addArrangedSubview(mark)
        welcome.addArrangedSubview(heading)
        header.contentView.fill(title, insets: .init(top: 10, leading: Style.margin, bottom: 10, trailing: 54))
        title.numberOfLines = 2
        retry.setTitle("Повторить", for: .normal)
        retry.tintColor = Style.action
        retry.addAction(UIAction { [weak self] _ in self?.onRetry?() }, for: .touchUpInside)
        bottom.axis = .vertical
        bottom.spacing = Style.small
        [notice, retry, composer].forEach(bottom.addArrangedSubview)
        [header, history, transcript, welcome, bottom].forEach {
            addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false
        }
        history.addAction(UIAction { [weak self] _ in self?.onHistory?() }, for: .touchUpInside)
        let usable = UILayoutGuide()
        addLayoutGuide(usable)
        centered = bottom.topAnchor.constraint(equalTo: usable.centerYAnchor, constant: 12)
        centered.priority = .defaultHigh
        docked = bottom.bottomAnchor.constraint(equalTo: usable.bottomAnchor, constant: -Style.small)
        docked.isActive = true
        NSLayoutConstraint.activate([
            usable.topAnchor.constraint(equalTo: guide.topAnchor), usable.bottomAnchor.constraint(equalTo: keyboardLayoutGuide.topAnchor),
            usable.leadingAnchor.constraint(equalTo: guide.leadingAnchor), usable.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            header.topAnchor.constraint(equalTo: guide.topAnchor, constant: Style.small),
            header.leadingAnchor.constraint(equalTo: usable.leadingAnchor, constant: Style.margin),
            header.trailingAnchor.constraint(equalTo: usable.trailingAnchor, constant: -Style.margin),
            header.heightAnchor.constraint(greaterThanOrEqualToConstant: 48),
            history.centerYAnchor.constraint(equalTo: header.centerYAnchor), history.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -4),
            welcome.bottomAnchor.constraint(equalTo: bottom.topAnchor, constant: -Style.margin),
            welcome.centerXAnchor.constraint(equalTo: usable.centerXAnchor),
            bottom.leadingAnchor.constraint(equalTo: header.leadingAnchor), bottom.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            bottom.bottomAnchor.constraint(lessThanOrEqualTo: usable.bottomAnchor, constant: -Style.small),
            transcript.topAnchor.constraint(equalTo: header.bottomAnchor, constant: Style.small),
            transcript.leadingAnchor.constraint(equalTo: bottom.leadingAnchor), transcript.trailingAnchor.constraint(equalTo: bottom.trailingAnchor),
            transcript.bottomAnchor.constraint(equalTo: bottom.topAnchor, constant: -Style.small)
        ])
    }
    public func display(_ state: ChatDisplay) {
        header.isHidden = state.isNew
        welcome.isHidden = !state.isNew
        transcript.isHidden = state.isNew
        if state.isNew { docked.isActive = false; centered.isActive = true }
        else { centered.isActive = false; docked.isActive = true }
        title.text = state.title
        notice.text = state.error ?? (state.waiting ? "Ассистент отвечает…" : nil)
        notice.isHidden = notice.text == nil
        retry.isHidden = !state.canRetry
        composer.display(text: state.draft, waiting: state.waiting)
    }
    public func displayMessages(_ lines: [MessageLine], conversation: String) {
        transcript.display(lines, conversation: conversation)
    }
    required init?(coder: NSCoder) { fatalError() }
}
