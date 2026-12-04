import UIKit

public enum Style {
    public static let small: CGFloat = 8, spacing: CGFloat = 12, margin: CGFloat = 16, radius: CGFloat = 24
    public static let panelFraction: CGFloat = 0.78, panelMax: CGFloat = 360
    public static let canvas = adaptive(0xf3f6fa, 0x101620)
    public static let ambient = adaptive(0xd7e7f4, 0x22364a)
    public static let ink = adaptive(0x142536, 0xf1f5fa)
    public static let secondary = adaptive(0x455b6d, 0xb4c4d2)
    public static let action = adaptive(0x155c86, 0x9dd8ff)
    public static let bubble = adaptive(0xd4e5fb, 0x273d56)
    public static let accent = adaptive(0xcee8fa, 0x244861)
    private static func adaptive(_ light: Int, _ dark: Int) -> UIColor {
        UIColor { trait in
            let n = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(n >> 16) / 255, green: CGFloat((n >> 8) & 255) / 255,
                           blue: CGFloat(n & 255) / 255, alpha: 1)
        }
    }

    public static func label(_ style: UIFont.TextStyle, color: UIColor = ink) -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.numberOfLines = 0
        return label
    }

    public static func button(_ symbol: String, label: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: symbol), for: .normal)
        button.tintColor = action
        button.accessibilityLabel = label
        button.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        return button
    }
}

public extension UIView {
    func fill(_ child: UIView, insets: NSDirectionalEdgeInsets = .zero) {
        addSubview(child)
        child.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            child.leadingAnchor.constraint(equalTo: leadingAnchor, constant: insets.leading),
            child.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -insets.trailing),
            child.topAnchor.constraint(equalTo: topAnchor, constant: insets.top),
            child.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -insets.bottom)
        ])
    }
}

public final class GlassSurface: UIVisualEffectView {
    public init() {
        let material: UIVisualEffect
        #if compiler(>=6.2)
        if #available(iOS 26, *) { material = UIGlassEffect(style: .regular) }
        else { material = UIBlurEffect(style: .systemThinMaterial) }
        #else
        material = UIBlurEffect(style: .systemThinMaterial)
        #endif
        super.init(effect: material)
        layer.cornerRadius = Style.radius
        layer.cornerCurve = .continuous
        clipsToBounds = true
    }
    required init?(coder: NSCoder) { fatalError() }
}

public final class AmbientCanvas: UIView {
    public override func draw(_ rect: CGRect) {
        Style.canvas.setFill()
        UIRectFill(bounds)
        let path = UIBezierPath()
        let w = bounds.width, h = bounds.height
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: w, y: 0))
        path.addLine(to: CGPoint(x: w, y: h * 0.42))
        path.addCurve(to: CGPoint(x: 0, y: h * 0.56),
                      controlPoint1: CGPoint(x: w * 0.66, y: h * 0.73),
                      controlPoint2: CGPoint(x: w * 0.33, y: h * 0.47))
        path.close()
        Style.ambient.withAlphaComponent(0.65).setFill()
        path.fill()
    }
    public override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)
        setNeedsDisplay()
    }
}
