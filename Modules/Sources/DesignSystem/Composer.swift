import UIKit

public final class Composer: UIView, UITextViewDelegate {
    public var onEdit: ((String) -> Void)?
    public var onAction: (() -> Void)?
    private let input = UITextView()
    private let hint = Style.label(.body, color: Style.secondary)
    private let action = Style.button("arrow.up", label: "Отправить сообщение")
    private var inputHeight: NSLayoutConstraint!

    public override init(frame: CGRect) {
        super.init(frame: frame)
        let surface = GlassSurface()
        fill(surface)
        input.backgroundColor = .clear
        input.textColor = Style.ink
        input.tintColor = Style.action
        input.font = .preferredFont(forTextStyle: .body)
        input.adjustsFontForContentSizeCategory = true
        input.textContainerInset = UIEdgeInsets(top: 10, left: 0, bottom: 10, right: 0)
        input.textContainer.lineFragmentPadding = 0
        input.accessibilityLabel = "Сообщение"
        input.delegate = self
        hint.text = "Сообщение"
        hint.isUserInteractionEnabled = false
        hint.isAccessibilityElement = false
        input.addSubview(hint)
        hint.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([hint.leadingAnchor.constraint(equalTo: input.leadingAnchor),
                                     hint.topAnchor.constraint(equalTo: input.topAnchor, constant: 10)])
        action.backgroundColor = Style.accent
        action.layer.cornerRadius = 22
        action.addAction(UIAction { [weak self] _ in self?.onAction?() }, for: .touchUpInside)
        let row = UIStackView(arrangedSubviews: [input, action])
        row.alignment = .center
        row.spacing = Style.small
        surface.contentView.fill(row, insets: .init(top: 4, leading: Style.margin, bottom: 4, trailing: 4))
        action.widthAnchor.constraint(equalToConstant: 44).isActive = true
        inputHeight = input.heightAnchor.constraint(equalToConstant: 44)
        inputHeight.isActive = true
    }

    public func display(text: String, waiting: Bool) {
        if input.text != text { input.text = text }
        hint.isHidden = !text.isEmpty
        action.setImage(UIImage(systemName: waiting ? "stop.fill" : "arrow.up"), for: .normal)
        action.accessibilityLabel = waiting ? "Остановить ответ" : "Отправить сообщение"
        action.isEnabled = waiting || !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        action.alpha = action.isEnabled ? 1 : 0.55
        setNeedsLayout()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        guard input.bounds.width > 0 else { return }
        let natural = ceil(input.sizeThatFits(CGSize(width: input.bounds.width, height: .greatestFiniteMagnitude)).height)
        let height = min(116, max(44, natural))
        if inputHeight.constant != height { inputHeight.constant = height }
        let scroll = natural > height
        if input.isScrollEnabled != scroll { input.isScrollEnabled = scroll }
    }
    public func textViewDidChange(_ textView: UITextView) { onEdit?(textView.text) }
    required init?(coder: NSCoder) { fatalError() }
}
