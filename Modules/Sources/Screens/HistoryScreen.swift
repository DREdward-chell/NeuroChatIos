import UIKit
import DesignSystem

public struct HistoryLine: Equatable {
    public let id: UUID, title: String, preview: String, date: Date
    public init(id: UUID, title: String, preview: String, date: Date) {
        self.id = id; self.title = title; self.preview = preview; self.date = date
    }
}

public final class HistoryScreen: UIView, UITableViewDataSource, UITableViewDelegate {
    public var onClose: (() -> Void)?
    public var onSelect: ((UUID?) -> Void)?
    private let list = UITableView(frame: .zero, style: .plain)
    private let note = Style.label(.body, color: Style.secondary)
    private var rows: [HistoryLine] = []

    public override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = Style.canvas
        let heading = Style.label(.title2)
        heading.text = "Диалоги"
        let close = Style.button("xmark", label: "Закрыть панель")
        close.addAction(UIAction { [weak self] _ in self?.onClose?() }, for: .touchUpInside)
        let header = GlassSurface()
        header.contentView.fill(UIStackView(arrangedSubviews: [heading, close]),
                                insets: .init(top: 0, leading: Style.margin, bottom: 0, trailing: 4))
        var config = UIButton.Configuration.tinted()
        config.image = UIImage(systemName: "square.and.pencil")
        config.imagePadding = Style.small
        config.title = "Новый диалог"
        config.cornerStyle = .capsule
        let newChat = UIButton(configuration: config)
        newChat.tintColor = Style.action
        newChat.addAction(UIAction { [weak self] _ in self?.onSelect?(nil) }, for: .touchUpInside)
        list.backgroundColor = .clear
        list.dataSource = self; list.delegate = self
        list.register(UITableViewCell.self, forCellReuseIdentifier: "Conversation")
        list.rowHeight = UITableView.automaticDimension
        list.estimatedRowHeight = 75
        note.textAlignment = .center
        let stack = UIStackView(arrangedSubviews: [header, newChat, note, list])
        stack.axis = .vertical; stack.spacing = Style.spacing
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Style.margin),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Style.margin),
            stack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: Style.small),
            stack.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor)
        ])
    }

    public func display(_ rows: [HistoryLine], error: String?) {
        self.rows = rows
        note.text = error ?? (rows.isEmpty ? "Здесь появятся ваши диалоги" : nil)
        note.isHidden = note.text == nil
        list.reloadData()
    }
    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }
    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "Conversation", for: indexPath)
        let row = rows[indexPath.row]
        var config = cell.defaultContentConfiguration()
        config.text = row.title
        config.textProperties.color = Style.ink
        config.textProperties.numberOfLines = 2
        config.secondaryText = row.date.formatted(date: .abbreviated, time: .shortened) + " · " + row.preview
        config.secondaryTextProperties.numberOfLines = 2
        config.secondaryTextProperties.color = Style.secondary
        cell.contentConfiguration = config
        cell.backgroundColor = .clear
        return cell
    }
    public func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        onSelect?(rows[indexPath.row].id)
    }
    required init?(coder: NSCoder) { fatalError() }
}
