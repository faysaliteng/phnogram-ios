import Foundation
import UIKit
import Display
import ComponentFlow
import TelegramPresentationData
import GlassBackgroundComponent

private func qrStudioParsePath(_ string: String) -> CGPath {
    let path = CGMutablePath()
    var numbers: [CGFloat] = []
    var command: Character?
    var current = ""

    func flushNumber() {
        if !current.isEmpty, let value = Double(current) {
            numbers.append(CGFloat(value))
        }
        current = ""
    }

    func apply() {
        guard let command else {
            return
        }
        switch command {
        case "M":
            var i = 0
            while i + 1 < numbers.count {
                if i == 0 {
                    path.move(to: CGPoint(x: numbers[i], y: numbers[i + 1]))
                } else {
                    path.addLine(to: CGPoint(x: numbers[i], y: numbers[i + 1]))
                }
                i += 2
            }
        case "L":
            var i = 0
            while i + 1 < numbers.count {
                path.addLine(to: CGPoint(x: numbers[i], y: numbers[i + 1]))
                i += 2
            }
        case "C":
            var i = 0
            while i + 5 < numbers.count {
                path.addCurve(to: CGPoint(x: numbers[i + 4], y: numbers[i + 5]), control1: CGPoint(x: numbers[i], y: numbers[i + 1]), control2: CGPoint(x: numbers[i + 2], y: numbers[i + 3]))
                i += 6
            }
        case "Z":
            path.closeSubpath()
        default:
            break
        }
        numbers.removeAll()
    }

    for character in string {
        if character.isLetter {
            flushNumber()
            apply()
            command = character
        } else if character == "-" {
            flushNumber()
            current.append(character)
        } else if character == " " || character == "," {
            flushNumber()
        } else if character == "." && current.contains(".") {
            flushNumber()
            current.append(character)
        } else {
            current.append(character)
        }
    }
    flushNumber()
    apply()
    return path
}

private enum QrStudioLuninGlyph {
    static let lunin = qrStudioParsePath("M10.832,8.022 C10.204,9.732 8.747,11.004 6.967,11.395 C5.188,11.787 3.332,11.244 2.044,9.956 C0.756,8.668 0.213,6.812 0.605,5.033 C0.996,3.253 2.268,1.796 3.978,1.168 C4.074,1.133 4.180,1.137 4.273,1.181 C4.366,1.224 4.438,1.303 4.472,1.400 C4.506,1.497 4.500,1.603 4.456,1.695 C3.925,2.794 3.877,4.063 4.322,5.199 C4.767,6.334 5.666,7.233 6.801,7.678 C7.937,8.123 9.206,8.075 10.305,7.544 C10.397,7.500 10.503,7.494 10.600,7.528 C10.697,7.562 10.776,7.634 10.819,7.727 C10.863,7.820 10.867,7.926 10.832,8.022 Z ")
    static let slashed = qrStudioParsePath("M2.044,9.956 L1.221,8.893 L0.695,7.678 L0.483,6.371 L0.605,5.033 L1.056,3.767 L1.797,2.669 L2.784,1.787 L3.978,1.168 L4.051,1.149 L4.127,1.145 L4.201,1.155 L4.273,1.181 L4.339,1.220 L4.394,1.270 L4.439,1.331 L4.472,1.400 L4.490,1.474 L4.493,1.549 L4.482,1.624 L4.456,1.695 L4.149,2.546 L4.023,3.433 L4.081,4.327 L4.322,5.199 L4.738,6.003 L5.303,6.697 L5.303,6.697 ZM10.832,8.022 L10.213,9.216 L9.331,10.203 L8.233,10.944 L6.967,11.395 L5.629,11.517 L4.322,11.305 L3.330,10.876 L6.621,7.585 L6.801,7.678 L7.673,7.919 L8.567,7.977 L9.454,7.851 L10.305,7.544 L10.376,7.518 L10.451,7.507 L10.526,7.510 L10.600,7.528 L10.669,7.561 L10.730,7.606 L10.780,7.661 L10.819,7.727 L10.845,7.799 L10.855,7.873 L10.851,7.949 ZM10.573,0.493 L10.787,0.350 L11.040,0.300 L11.293,0.350 L11.507,0.493 L11.650,0.707 L11.700,0.960 L11.650,1.213 L11.507,1.427 L1.427,11.507 L1.213,11.650 L0.960,11.700 L0.707,11.650 L0.493,11.507 L0.350,11.293 L0.300,11.040 L0.350,10.787 L0.493,10.573 Z")

    static func image(slashed: Bool, color: UIColor) -> UIImage? {
        return generateImage(CGSize(width: 12.0, height: 12.0), rotatedContext: { size, context in
            context.clear(CGRect(origin: CGPoint(), size: size))
            context.addPath(slashed ? self.slashed : self.lunin)
            context.setFillColor(color.cgColor)
            context.fillPath(using: .evenOdd)
        })
    }
}

private final class QrStudioPillLabelView: UIView {
    struct Content: Equatable {
        var prefix: String
        var slashed: Bool
        var title: String
        var detail: String
        var hasSeparator: Bool
    }

    static let padding: CGFloat = 12.0
    private static let luninSide: CGFloat = 12.0
    private static let luninSpacing: CGFloat = 1.0
    private static let dotSide: CGFloat = 3.0
    private static let dotSpacing: CGFloat = 5.0
    private static let titleFont = Font.medium(12.0)
    private static let detailFont = Font.with(size: 12.0, traits: .monospacedNumbers)
    private static let wordSpacing: CGFloat = 4.0

    private let prefixLabel = UILabel()
    private let luninView = UIImageView()
    private let titleLabel = UILabel()
    private let dotLayer = SimpleLayer()
    private let detailLabel = UILabel()
    private var content: Content?
    private var color: UIColor?

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.isUserInteractionEnabled = false
        self.addSubview(self.prefixLabel)
        self.addSubview(self.luninView)
        self.addSubview(self.titleLabel)
        self.layer.addSublayer(self.dotLayer)
        self.addSubview(self.detailLabel)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private static func titleFont(_ content: Content) -> UIFont {
        return content.hasSeparator ? self.titleFont : self.detailFont
    }

    private static func title(_ text: String, font: UIFont, color: UIColor) -> NSAttributedString {
        return NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color, .kern: -0.24])
    }

    private static func detail(_ text: String, color: UIColor) -> NSAttributedString {
        return NSAttributedString(string: text, attributes: [.font: self.detailFont, .foregroundColor: color, .kern: -0.24])
    }

    static func width(_ content: Content) -> CGFloat {
        let bounds = CGSize(width: 1000.0, height: 100.0)
        let title = ceil(self.title(content.title, font: self.titleFont(content), color: .white).boundingRect(with: bounds, options: .usesLineFragmentOrigin, context: nil).width)
        let detail = ceil(self.detail(content.detail, color: .white).boundingRect(with: bounds, options: .usesLineFragmentOrigin, context: nil).width)
        var width = self.luninSide + self.luninSpacing + title + detail
        if !content.prefix.isEmpty {
            width += ceil(self.detail(content.prefix, color: .white).boundingRect(with: bounds, options: .usesLineFragmentOrigin, context: nil).width) + self.wordSpacing
        }
        if content.hasSeparator {
            width += self.dotSpacing * 2.0 + self.dotSide
        } else if !content.detail.isEmpty {
            width += self.wordSpacing
        }
        return width
    }

    func update(content: Content, color: UIColor, size: CGSize, transition: ComponentTransition) {
        if self.content?.slashed != content.slashed || self.color != color {
            self.luninView.image = QrStudioLuninGlyph.image(slashed: content.slashed, color: color)
        }
        if self.content?.prefix != content.prefix || self.color != color {
            self.prefixLabel.attributedText = QrStudioPillLabelView.detail(content.prefix, color: color)
        }
        if self.content?.title != content.title || self.content?.hasSeparator != content.hasSeparator || self.color != color {
            self.titleLabel.attributedText = QrStudioPillLabelView.title(content.title, font: QrStudioPillLabelView.titleFont(content), color: color)
        }
        if self.content?.detail != content.detail || self.color != color {
            self.detailLabel.attributedText = QrStudioPillLabelView.detail(content.detail, color: color)
        }
        self.dotLayer.backgroundColor = color.withMultipliedAlpha(0.5).cgColor
        self.content = content
        self.color = color

        let midY = size.height * 0.5
        var x = floor((size.width - QrStudioPillLabelView.width(content)) * 0.5)

        func place(_ label: UILabel, font: UIFont) {
            let textSize = label.sizeThatFits(CGSize(width: 1000.0, height: 100.0))
            let baseline = midY + font.capHeight * 0.5
            transition.setFrame(view: label, frame: CGRect(x: x, y: ((baseline - font.ascender) * UIScreenScale).rounded() / UIScreenScale, width: ceil(textSize.width), height: ceil(textSize.height)))
            x += ceil(textSize.width)
        }
        self.prefixLabel.isHidden = content.prefix.isEmpty
        if !content.prefix.isEmpty {
            place(self.prefixLabel, font: QrStudioPillLabelView.detailFont)
            x += QrStudioPillLabelView.wordSpacing
        }
        let luninSide = QrStudioPillLabelView.luninSide
        transition.setFrame(view: self.luninView, frame: CGRect(x: x, y: midY - luninSide * 0.5, width: luninSide, height: luninSide))
        x += luninSide + QrStudioPillLabelView.luninSpacing
        place(self.titleLabel, font: QrStudioPillLabelView.titleFont(content))
        self.dotLayer.isHidden = !content.hasSeparator
        if content.hasSeparator {
            x += QrStudioPillLabelView.dotSpacing
            let dotSide = QrStudioPillLabelView.dotSide
            transition.setFrame(layer: self.dotLayer, frame: CGRect(x: x, y: midY - dotSide * 0.5, width: dotSide, height: dotSide))
            self.dotLayer.cornerRadius = dotSide * 0.5
            x += dotSide + QrStudioPillLabelView.dotSpacing
        } else {
            x += QrStudioPillLabelView.wordSpacing
        }
        place(self.detailLabel, font: QrStudioPillLabelView.detailFont)
    }
}

final class QrStudioCodePillView: UIView {
    struct Texts: Equatable {
        var free: String
        var removeFee: (prefix: String, suffix: String)
        var permanent: String
        var expiresIn: (String) -> String

        static func ==(lhs: Texts, rhs: Texts) -> Bool {
            return lhs.free == rhs.free && lhs.removeFee == rhs.removeFee && lhs.permanent == rhs.permanent
        }
    }

    static let height: CGFloat = 24.0

    var tapPaid: (() -> Void)?
    var openMenu: ((UIView) -> Void)?
    var needsNextCode: (() -> Void)?

    let glass = GlassContextExtractableContainer()
    private let pressFeedback = UIImpactFeedbackGenerator(style: .rigid)
    private let glyphLabel = QrStudioPillLabelView()
    private let touchView = UIView()
    private let foregroundView = UIView()
    private let whiteClipView = UIView()
    private let whiteGlass = GlassBackgroundView()
    private let whiteMask = CAShapeLayer()
    private let flashLayer = SimpleLayer()
    private let flashMask = CAShapeLayer()
    private let inkLabel = QrStudioPillLabelView()
    private let inkMask = CAShapeLayer()
    private let particlesLayer = SimpleLayer()
    private let haloLayer = CAShapeLayer()
    private var coreLayers: [CAShapeLayer] = []

    private var state = QrStudioCodeState()
    private var price: Int64 = 0
    private var ink = QrStudioColor(0.5, 0.5, 0.5)
    private var isLight = false
    private var texts: Texts?
    private var labelText: String = ""
    private var shatter: QrStudioShatter?
    private var displayLink: SharedDisplayLinkDriver.Link?
    private var lastShapeTick: Double = -1.0
    private var isPressed = false
    private var pillWidth: CGFloat = 0.0

    private static let heatLevels = 3
    private static let alphaLevels = 5
    private static let particleMargin = CGSize(width: 90.0, height: 76.0)

    override init(frame: CGRect) {
        super.init(frame: frame)

        self.glass.morphsIntoContextMenu = true
        self.addSubview(self.glass)

        self.glass.contentView.addSubview(self.glyphLabel)

        self.foregroundView.isUserInteractionEnabled = false
        self.addSubview(self.foregroundView)

        self.whiteClipView.isUserInteractionEnabled = false
        self.whiteClipView.clipsToBounds = true
        self.whiteClipView.layer.cornerCurve = .continuous
        self.whiteClipView.layer.mask = self.whiteMask
        self.glass.contentView.addSubview(self.whiteClipView)
        self.whiteGlass.isUserInteractionEnabled = false
        self.whiteClipView.addSubview(self.whiteGlass)

        self.flashLayer.backgroundColor = UIColor.white.cgColor
        self.flashLayer.mask = self.flashMask
        self.flashLayer.opacity = 0.0
        self.glass.contentView.layer.addSublayer(self.flashLayer)

        self.inkLabel.isUserInteractionEnabled = false
        self.inkLabel.layer.mask = self.inkMask
        self.glass.contentView.addSubview(self.inkLabel)

        self.particlesLayer.isHidden = true
        self.foregroundView.layer.addSublayer(self.particlesLayer)
        self.haloLayer.compositingFilter = "plusL"
        self.particlesLayer.addSublayer(self.haloLayer)
        for _ in 0 ..< QrStudioCodePillView.heatLevels * QrStudioCodePillView.alphaLevels {
            let layer = CAShapeLayer()
            self.particlesLayer.addSublayer(layer)
            self.coreLayers.append(layer)
        }

        self.glass.contentView.addSubview(self.touchView)
        self.touchView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.handleTap(_:))))
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        return self.bounds.insetBy(dx: -10.0, dy: -10.0).contains(point)
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard self.point(inside: point, with: event), self.isUserInteractionEnabled, !self.isHidden, self.alpha > 0.01 else {
            return nil
        }
        return self.touchView
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        if !self.state.removeFee {
            self.setPressed(true)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        self.setPressed(false)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesCancelled(touches, with: event)
        self.setPressed(false)
    }

    private func setPressed(_ isPressed: Bool) {
        guard self.isPressed != isPressed else {
            return
        }
        self.isPressed = isPressed
        let scale: CGFloat = isPressed ? 0.93 : 1.0
        let from = self.layer.presentation()?.value(forKeyPath: "transform.scale") as? CGFloat ?? (isPressed ? 1.0 : 0.93)
        self.layer.transform = CATransform3DMakeScale(scale, scale, 1.0)
        if isPressed {
            self.pressFeedback.prepare()
            let animation = CABasicAnimation(keyPath: "transform.scale")
            animation.fromValue = from
            animation.toValue = scale
            animation.duration = 0.14
            animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            self.layer.add(animation, forKey: "press")
        } else {
            let stiffness = pow(2.0 * Double.pi / 0.28, 2.0)
            let animation = CASpringAnimation(keyPath: "transform.scale")
            animation.fromValue = from
            animation.toValue = scale
            animation.mass = 1.0
            animation.stiffness = stiffness
            animation.damping = 2.0 * stiffness.squareRoot()
            animation.duration = animation.settlingDuration
            self.layer.add(animation, forKey: "press")
        }
    }

    /// VoiceOver: the pill is one button reading its words as shown ("Remove 100 fee", "Free · Expires in 0:59"),
    /// worded at the time of the query so a countdown stays current; activation does what the tap does.
    override var isAccessibilityElement: Bool {
        get {
            return self.texts != nil && !self.isHidden && self.alpha > 0.01
        } set(value) {
        }
    }
    
    override var accessibilityLabel: String? {
        get {
            guard let content = self.labelContent(at: QrStudioClock.now) else {
                return nil
            }
            return [content.prefix, content.title, content.detail].filter({ !$0.isEmpty }).joined(separator: " ")
        } set(value) {
        }
    }
    
    override var accessibilityTraits: UIAccessibilityTraits {
        get {
            return .button
        } set(value) {
        }
    }
    
    override func accessibilityActivate() -> Bool {
        if self.state.removeFee {
            self.openMenu?(self.glass)
        } else {
            self.tapPaid?()
        }
        return true
    }
    
    @objc private func handleTap(_ recognizer: UITapGestureRecognizer) {
        guard case .ended = recognizer.state else {
            return
        }
        if self.state.removeFee {
            self.openMenu?(self.glass)
        } else {
            self.tapPaid?()
        }
    }

    func animatePourBump() {
        let animation = CAKeyframeAnimation(keyPath: "transform.scale")
        animation.values = [0.0, 0.0, 0.08, 0.0]
        animation.keyTimes = [0.0, NSNumber(value: QrStudioBurn.refill / 0.74), NSNumber(value: (QrStudioBurn.refill + 0.06) / 0.74), 1.0]
        animation.timingFunctions = [CAMediaTimingFunction(name: .linear), CAMediaTimingFunction(name: .easeOut), CAMediaTimingFunction(name: .easeInEaseOut)]
        animation.duration = 0.74
        animation.isAdditive = true
        self.layer.add(animation, forKey: "pourBump")
    }

    func startShatter(at time: Double) {
        self.startShatter(at: time, level: QrStudioBurn.level(self.state, at: time))
    }

    func startShatter(at time: Double, level: Double) {
        guard level > 0.005, self.pillWidth > 0.0 else {
            return
        }
        self.shatter = QrStudioShatter(at: time, width: self.pillWidth, level: level)
        self.updateDisplayLink()
    }

    private func labelContent(at time: Double) -> QrStudioPillLabelView.Content? {
        guard let texts = self.texts else {
            return nil
        }
        if !self.state.removeFee {
            return QrStudioPillLabelView.Content(prefix: texts.removeFee.prefix, slashed: false, title: "\(self.price)", detail: texts.removeFee.suffix, hasSeparator: false)
        }
        let detail: String
        if self.state.expires {
            detail = texts.expiresIn(QrStudioBurn.clock(self.state.remaining(at: time)))
        } else {
            detail = texts.permanent
        }
        return QrStudioPillLabelView.Content(prefix: "", slashed: true, title: texts.free, detail: detail, hasSeparator: true)
    }

    private var glyphColor: UIColor {
        return self.isLight ? UIColor(white: 0.1, alpha: 1.0) : UIColor(white: 0.96, alpha: 1.0)
    }

    private var inkLabelColor: UIColor {
        return self.isLight ? .white : self.ink.uiColor
    }

    private func updateLabels(at time: Double, size: CGSize, transition: ComponentTransition) {
        guard let content = self.labelContent(at: time) else {
            return
        }
        self.glyphLabel.update(content: content, color: self.glyphColor, size: size, transition: transition)
        self.inkLabel.update(content: content, color: self.inkLabelColor, size: size, transition: transition)
    }

    private(set) var isTaken = false

    func setTaken(_ isTaken: Bool, animated: Bool = true) {
        guard self.isTaken != isTaken else {
            return
        }
        self.isTaken = isTaken
        guard animated else {
            self.foregroundView.layer.removeAllAnimations()
            self.foregroundView.alpha = isTaken ? 0.0 : 1.0
            return
        }
        UIView.animate(withDuration: isTaken ? 0.16 / 3.0 : 0.25, delay: isTaken ? 0.0 : 0.2, options: [.beginFromCurrentState, .curveEaseInOut], animations: {
            self.foregroundView.alpha = isTaken ? 0.0 : 1.0
        })
    }

    func update(state: QrStudioCodeState, price: Int64, ink: QrStudioColor, isLight: Bool, glassTint: GlassBackgroundView.TintColor, texts: Texts, transition: ComponentTransition) -> CGSize {
        let previousState = self.state
        let colorsChanged = self.appliedSizeOnce && (self.isLight != isLight || self.ink != ink)
        if self.appliedSizeOnce && self.isLight != isLight && !transition.animation.isImmediate {
            qrStudioCrossfadeGlass(self.glass)
        }
        self.state = state
        self.price = price
        self.ink = ink
        self.isLight = isLight
        self.texts = texts

        let time = QrStudioClock.now
        let contentWidth = self.labelContent(at: time).map(QrStudioPillLabelView.width) ?? 0.0
        let size = CGSize(width: ceil(contentWidth) + QrStudioPillLabelView.padding * 2.0, height: QrStudioCodePillView.height)
        self.pillWidth = size.width

        if previousState.removeFee != state.removeFee || previousState.expires != state.expires {
            let fade = CATransition()
            fade.type = .fade
            fade.duration = 0.2
            self.glyphLabel.layer.add(fade, forKey: "text")
            self.inkLabel.layer.add(fade, forKey: "text")
        }
        if colorsChanged && !transition.animation.isImmediate {
            let fade = CATransition()
            fade.type = .fade
            fade.duration = 0.35
            self.glyphLabel.layer.add(fade, forKey: "colors")
            self.inkLabel.layer.add(fade, forKey: "colors")
        }

        let sizeChanged = self.appliedSize != size
        self.appliedSize = size
        if sizeChanged && !transition.animation.isImmediate && self.appliedSizeOnce {
            UIView.animate(withDuration: QrStudioCodePillView.resizeDuration, delay: 0.0, usingSpringWithDamping: QrStudioCodePillView.resizeDamping, initialSpringVelocity: 0.0, options: [.beginFromCurrentState, .allowUserInteraction], animations: {
                self.applyLayout(size: size, glassTint: glassTint, time: time, transition: .immediate)
            })
        } else {
            self.applyLayout(size: size, glassTint: glassTint, time: time, transition: transition)
        }
        self.appliedSizeOnce = true

        self.lastShapeTick = -1.0
        self.applyFrame(time: time)
        self.updateDisplayLink()
        return size
    }

    static let resizeDuration: Double = 0.5
    static let resizeDamping: CGFloat = 0.82
    private var appliedSize = CGSize()
    private var appliedSizeOnce = false

    private func applyLayout(size: CGSize, glassTint: GlassBackgroundView.TintColor, time: Double, transition: ComponentTransition) {
        let isLight = self.isLight
        let ink = self.ink
        let bounds = CGRect(origin: CGPoint(), size: size)
        transition.setFrame(view: self.glass, frame: bounds)
        self.touchView.frame = CGRect(origin: CGPoint(), size: size)
        self.glass.nativeBlurRadius = QrStudioGlass.blurRadius(glassTint)
        self.glass.update(size: size, cornerRadius: size.height * 0.5, isDark: QrStudioGlass.glassIsDark(!isLight, tint: glassTint), tintColor: glassTint, isInteractive: true, transition: transition)
        transition.setFrame(view: self.glyphLabel, frame: bounds)

        let tint = isLight ? ink.uiColor.withAlphaComponent(0.85) : UIColor(white: 1.0, alpha: 0.82)
        transition.setFrame(view: self.foregroundView, frame: bounds)
        transition.setFrame(view: self.whiteClipView, frame: bounds)
        transition.setCornerRadius(layer: self.whiteClipView.layer, cornerRadius: size.height * 0.5)
        transition.setFrame(view: self.whiteGlass, frame: bounds)
        self.whiteGlass.update(size: size, cornerRadius: size.height * 0.5, isDark: !isLight, tintColor: .init(kind: .custom(style: .default, color: tint)), transition: transition)
        transition.setFrame(view: self.inkLabel, frame: bounds)
        self.updateLabels(at: time, size: size, transition: transition)
        self.flashLayer.frame = bounds
        self.flashLayer.cornerRadius = size.height * 0.5

        let margin = QrStudioCodePillView.particleMargin
        self.particlesLayer.frame = bounds.insetBy(dx: -margin.width, dy: -margin.height)
    }

    var isActive: Bool = true {
        didSet {
            if self.isActive != oldValue {
                self.updateDisplayLink()
            }
        }
    }

    private var needsDisplayLink: Bool {
        if let shatter = self.shatter, QrStudioClock.now - shatter.at < QrStudioShatter.duration {
            return true
        }
        return self.isActive && self.state.removeFee && self.state.expires && self.window != nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        self.updateDisplayLink()
    }

    private func updateDisplayLink() {
        if self.needsDisplayLink {
            if self.displayLink == nil {
                self.displayLink = SharedDisplayLinkDriver.shared.add(framesPerSecond: .fps(60), { [weak self] _ in
                    self?.tick()
                })
            }
        } else {
            self.displayLink = nil
        }
    }

    private func tick() {
        let time = QrStudioClock.now
        if self.state.needsNextCode(at: time) {
            self.needsNextCode?()
        }
        if let shatter = self.shatter, time - shatter.at >= QrStudioShatter.duration {
            self.shatter = nil
        }
        self.applyFrame(time: time)
        self.updateDisplayLink()
    }

    private func applyFrame(time: Double) {
        let size = CGSize(width: self.pillWidth, height: QrStudioCodePillView.height)
        guard size.width > 0.0 else {
            return
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let rect = CGRect(origin: CGPoint(), size: size)
        let pouring = QrStudioBurn.isPouring(self.state, at: time)
        let shapeTick = pouring ? time : floor(time * 20.0) / 20.0
        if shapeTick != self.lastShapeTick {
            self.lastShapeTick = shapeTick
            let front = QrStudioBurn.front(self.state, width: size.width, at: shapeTick)
            let path = QrStudioBurn.cutPath(front: front, rect: rect, time: shapeTick, liquid: QrStudioBurn.liquid(self.state, at: shapeTick))
            self.whiteMask.path = path
            self.inkMask.path = path
            self.flashMask.path = path
            let hasWhite = path != nil
            self.whiteClipView.isHidden = !hasWhite
            self.inkLabel.isHidden = !hasWhite

            if self.state.removeFee && self.state.expires {
                self.updateLabels(at: time, size: size, transition: .immediate)
            }
        }

        if let shatter = self.shatter {
            let since = time - shatter.at
            let snap = max(0.0, 1.0 - since / 0.06)
            self.whiteClipView.alpha = CGFloat(snap)
            self.inkLabel.alpha = CGFloat(snap)
        } else {
            self.whiteClipView.alpha = 1.0
            self.inkLabel.alpha = 1.0
        }
        self.flashLayer.opacity = Float(0.7 * QrStudioBurn.flash(self.state, at: time))

        var particles = QrStudioBurn.timerParticles(self.state, pill: size, at: time)
        if let shatter = self.shatter {
            particles.append(contentsOf: QrStudioBurn.shatterParticles(shatter, at: time))
        }
        self.drawParticles(particles)

        CATransaction.commit()
    }

    private func drawParticles(_ particles: [QrStudioParticle]) {
        self.particlesLayer.isHidden = particles.isEmpty
        guard !particles.isEmpty else {
            return
        }
        let margin = QrStudioCodePillView.particleMargin
        let heatLevels = QrStudioCodePillView.heatLevels
        let alphaLevels = QrStudioCodePillView.alphaLevels
        let halo = CGMutablePath()
        var cores = [CGMutablePath](repeating: CGMutablePath(), count: heatLevels * alphaLevels)
        for i in 0 ..< cores.count {
            cores[i] = CGMutablePath()
        }
        var haloAlpha = 0.0
        for particle in particles {
            let rect = CGRect(x: particle.x + margin.width - particle.radius, y: particle.y + margin.height - particle.radius, width: particle.radius * 2.0, height: particle.radius * 2.0)
            if particle.halo {
                halo.addEllipse(in: rect)
                haloAlpha = max(haloAlpha, particle.alpha)
            } else {
                let heatIndex = min(heatLevels - 1, Int(particle.heat * Double(heatLevels)))
                let alphaIndex = min(alphaLevels - 1, Int(particle.alpha * Double(alphaLevels)))
                cores[heatIndex * alphaLevels + alphaIndex].addEllipse(in: rect)
            }
        }
        let hot = self.isLight ? self.ink.pastel : QrStudioColor(1.0, 1.0, 1.0)
        let ash = self.isLight ? self.ink : QrStudioColor(1.0, 1.0, 1.0)
        self.haloLayer.frame = self.particlesLayer.bounds
        self.haloLayer.path = halo
        self.haloLayer.fillColor = hot.uiColor.cgColor
        self.haloLayer.opacity = Float(min(1.0, haloAlpha * 2.0))
        self.haloLayer.compositingFilter = self.isLight ? nil : "plusL"
        for heatIndex in 0 ..< heatLevels {
            let heat = (Double(heatIndex) + 0.5) / Double(heatLevels)
            let tone = QrStudioColor.mix(ash, hot, CGFloat(heat))
            for alphaIndex in 0 ..< alphaLevels {
                let layer = self.coreLayers[heatIndex * alphaLevels + alphaIndex]
                layer.frame = self.particlesLayer.bounds
                layer.path = cores[heatIndex * alphaLevels + alphaIndex]
                layer.fillColor = tone.uiColor.cgColor
                layer.opacity = Float((Double(alphaIndex) + 0.5) / Double(alphaLevels))
            }
        }
    }
}
