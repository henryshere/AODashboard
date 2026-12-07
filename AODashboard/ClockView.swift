import UIKit
import CoreText

final class ClockView: UIView {

    private let hourTensLabel = UILabel()
    private let hourOnesLabel = UILabel()
    private let minuteTensLabel = UILabel()
    private let minuteOnesLabel = UILabel()
    private let secondsLabel = UILabel()
    private let badgeGlowView = UIView()
    private let badgeView = UIView()

    private static let hourCenterRatio: CGFloat = 0.23876
    private static let minuteCenterRatio: CGFloat = 0.76436
    private static let landscapeHourCenterRatio: CGFloat = 0.24457
    private static let landscapeMinuteCenterRatio: CGFloat = 0.75543

    // Every digit sits in a fixed advance column, so the slots never move and only the ink inside a
    // slot changes with the digit. Portrait keeps the two slots of a row 30 pt apart; landscape pins
    // the two advance boxes to either side of a 220 pt channel centred on the card. Futura's digit
    // ink spans 3.9...257.8 of a 259.2 pt advance, so it never leaves its box and the seconds badge
    // stays clear of the numerals.
    private static let portraitSlotGap: CGFloat = 30
    private static let landscapeChannel: CGFloat = 220

    private let numeralFont = UIFont(name: "Futura-Medium", size: 420)
        ?? UIFont.monospacedDigitSystemFont(ofSize: 420, weight: .medium)
    private let secondsFont = UIFont.monospacedDigitSystemFont(ofSize: 100, weight: .light)

    private var palette: Palette = Theme.night
    private var lastHourText = ""
    private var lastMinuteText = ""
    private var slotWidth: CGFloat = 0

    private var digitLabels: [UILabel] {
        return [hourTensLabel, hourOnesLabel, minuteTensLabel, minuteOnesLabel]
    }

    enum Layout {
        case portrait
        case landscape
    }

    var layout: Layout = .portrait {
        didSet {
            setNeedsLayout()
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width
        let height = bounds.height
        let centerX = width / 2.0

        let tensX: CGFloat
        let onesX: CGFloat
        let hourY: CGFloat
        let minuteY: CGFloat

        switch layout {
        case .portrait:
            let rowWidth = slotWidth * 2 + ClockView.portraitSlotGap
            tensX = centerX - rowWidth / 2.0
            onesX = tensX + slotWidth + ClockView.portraitSlotGap
            hourY = height * ClockView.hourCenterRatio
            minuteY = height * ClockView.minuteCenterRatio
        case .landscape:
            tensX = centerX - ClockView.landscapeChannel / 2.0 - slotWidth
            onesX = centerX + ClockView.landscapeChannel / 2.0
            hourY = height * ClockView.landscapeHourCenterRatio
            minuteY = height * ClockView.landscapeMinuteCenterRatio
        }

        layout(digit: hourTensLabel, originX: tensX, centerY: hourY)
        layout(digit: hourOnesLabel, originX: onesX, centerY: hourY)
        layout(digit: minuteTensLabel, originX: tensX, centerY: minuteY)
        layout(digit: minuteOnesLabel, originX: onesX, centerY: minuteY)

        let glowSize: CGFloat = 172
        badgeGlowView.frame = CGRect(
            x: (width - glowSize) / 2.0,
            y: (height - glowSize) / 2.0,
            width: glowSize,
            height: glowSize
        )
        badgeGlowView.layer.shadowPath = UIBezierPath(ovalIn: badgeGlowView.bounds).cgPath

        let badgeSize: CGFloat = 160
        badgeView.frame = CGRect(
            x: (width - badgeSize) / 2.0,
            y: (height - badgeSize) / 2.0,
            width: badgeSize,
            height: badgeSize
        )

        let secondsSize = secondsLabel.sizeThatFits(CGSize(width: badgeSize, height: 200))
        secondsLabel.frame = CGRect(
            x: (width - badgeSize) / 2.0,
            y: (height - secondsSize.height) / 2.0,
            width: badgeSize,
            height: secondsSize.height
        )
    }

    func update(date: Date) {
        let components = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        let hourText = String(format: "%02d", components.hour ?? 0)
        let minuteText = String(format: "%02d", components.minute ?? 0)
        let secondText = String(format: "%02d", components.second ?? 0)

        if hourText != lastHourText {
            lastHourText = hourText
            applyDigits(hourText, tens: hourTensLabel, ones: hourOnesLabel)
            setNeedsLayout()
        }
        if minuteText != lastMinuteText {
            lastMinuteText = minuteText
            applyDigits(minuteText, tens: minuteTensLabel, ones: minuteOnesLabel)
            setNeedsLayout()
        }
        secondsLabel.text = secondText
    }

    func apply(_ palette: Palette) {
        self.palette = palette
        let hourText = lastHourText.isEmpty ? "00" : lastHourText
        let minuteText = lastMinuteText.isEmpty ? "00" : lastMinuteText
        applyDigits(hourText, tens: hourTensLabel, ones: hourOnesLabel)
        applyDigits(minuteText, tens: minuteTensLabel, ones: minuteOnesLabel)
        for label in digitLabels {
            label.textColor = palette.numeral
        }
        secondsLabel.textColor = palette.accent
        badgeGlowView.backgroundColor = palette.badgeFill
        badgeGlowView.layer.shadowColor = palette.badgeGlow.cgColor
        badgeGlowView.layer.shadowOpacity = 1
        badgeGlowView.layer.shadowRadius = palette.isDay ? 12 : 18
        badgeGlowView.layer.shadowOffset = .zero
        badgeView.backgroundColor = palette.badgeFill
        badgeView.layer.borderColor = palette.badgeRing.cgColor
        startBreathing()
        setNeedsLayout()
    }

    private func startBreathing() {
        guard badgeGlowView.layer.animation(forKey: "breathe") == nil else { return }
        let animation = CABasicAnimation(keyPath: "shadowOpacity")
        animation.fromValue = 0.6
        animation.toValue = 1.0
        animation.duration = 2.5
        animation.autoreverses = true
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        badgeGlowView.layer.add(animation, forKey: "breathe")
    }

    var clockAccessibilityText: String {
        return "\(lastHourText):\(lastMinuteText)"
    }

    private func configure() {
        backgroundColor = .clear
        isUserInteractionEnabled = false

        secondsLabel.font = secondsFont
        measureSlotWidth()

        for label in digitLabels {
            label.font = numeralFont
            label.textAlignment = .left
            label.numberOfLines = 1
            label.lineBreakMode = .byClipping
            label.adjustsFontSizeToFitWidth = false
            label.backgroundColor = .clear
            label.textColor = palette.numeral
            addSubview(label)
        }

        badgeGlowView.layer.cornerRadius = 86
        badgeGlowView.isUserInteractionEnabled = false
        addSubview(badgeGlowView)

        badgeView.layer.cornerRadius = 80
        badgeView.layer.borderWidth = 1
        badgeView.isUserInteractionEnabled = false
        addSubview(badgeView)

        secondsLabel.textAlignment = .center
        secondsLabel.backgroundColor = .clear
        addSubview(secondsLabel)

        isAccessibilityElement = true
        accessibilityLabel = "时间"
    }

    private func applyDigits(_ text: String, tens: UILabel, ones: UILabel) {
        let characters = Array(text)
        tens.text = characters.count > 0 ? String(characters[0]) : ""
        ones.text = characters.count > 1 ? String(characters[1]) : ""
    }

    // Widest digit advance in the numeral font. Futura Medium gives every digit the same 259.2 pt
    // advance at 420 pt; taking the widest keeps the columns fixed for the fallback font too.
    private func measureSlotWidth() {
        var widest: CGFloat = 0
        for digit in "0123456789" {
            let string = NSAttributedString(string: String(digit), attributes: [.font: numeralFont])
            let line = CTLineCreateWithAttributedString(string)
            var ascent: CGFloat = 0
            var descent: CGFloat = 0
            let width = CTLineGetTypographicBounds(line, &ascent, &descent, nil)
            widest = max(widest, width)
        }
        slotWidth = widest
    }

    private func layout(digit label: UILabel, originX: CGFloat, centerY: CGFloat) {
        let labelWidth = slotWidth + 40
        let size = label.sizeThatFits(CGSize(width: labelWidth, height: .greatestFiniteMagnitude))
        label.frame = CGRect(x: originX, y: centerY - size.height / 2.0, width: labelWidth, height: size.height)
    }
}
