import UIKit

struct Palette {
    let isDay: Bool
    let pageTop: UIColor
    let page: UIColor
    let card: UIColor
    let cardBorder: UIColor
    let cardHighlight: UIColor
    let cardShadow: UIColor
    let tile: UIColor
    let border: UIColor
    let numeral: UIColor
    let title: UIColor
    let unit: UIColor
    let accent: UIColor
    let failure: UIColor
    let badgeFill: UIColor
    let badgeRing: UIColor
    let badgeGlow: UIColor
}

enum Theme {
    static let night = Palette(
        isDay: false,
        pageTop: UIColor(hex: 0x04060B),
        page: UIColor(hex: 0x0B111D),
        card: UIColor(hex: 0x0C1220),
        cardBorder: UIColor(hex: 0xFFFFFF, alpha: 0.07),
        cardHighlight: UIColor(hex: 0xFFFFFF, alpha: 0.05),
        cardShadow: UIColor(hex: 0x000000, alpha: 0.28),
        tile: UIColor(hex: 0x111827),
        border: UIColor(hex: 0x1F2937),
        numeral: UIColor(hex: 0xF5F7FA),
        title: UIColor(hex: 0x7E8FA6),
        unit: UIColor(hex: 0x64748B),
        accent: UIColor(hex: 0x2DD4BF),
        failure: UIColor(hex: 0xF87171),
        badgeFill: UIColor(hex: 0x131C2C),
        badgeRing: UIColor(hex: 0x2DD4BF, alpha: 0.55),
        badgeGlow: UIColor(hex: 0x2DD4BF, alpha: 0.28)
    )

    static let day = Palette(
        isDay: true,
        pageTop: UIColor(hex: 0xF7F2E8),
        page: UIColor(hex: 0xECE5D6),
        card: UIColor(hex: 0xFCFAF4),
        cardBorder: UIColor(hex: 0x14181F, alpha: 0.09),
        cardHighlight: UIColor(hex: 0xFFFFFF, alpha: 0.85),
        cardShadow: UIColor(red: 84/255, green: 70/255, blue: 46/255, alpha: 0.14),
        tile: UIColor(hex: 0xFFFFFF),
        border: UIColor(hex: 0xE3DDD1),
        numeral: UIColor(hex: 0x14181F),
        title: UIColor(hex: 0x79838F),
        unit: UIColor(hex: 0x4B5563),
        accent: UIColor(hex: 0x0F766E),
        failure: UIColor(hex: 0xDC2626),
        badgeFill: UIColor(hex: 0xFFFFFF),
        badgeRing: UIColor(hex: 0x0F766E, alpha: 0.50),
        badgeGlow: UIColor(hex: 0x0F766E, alpha: 0.18)
    )

    // Auto follows the real sunrise and sunset for the located city. Without them (no fix yet, or
    // the outdoor fetch failed) it falls back to the fixed 06:00 / 18:00 band.
    static func effectiveMode(for mode: AppearanceMode,
                              date: Date = Date(),
                              sunrise: Date? = nil,
                              sunset: Date? = nil) -> AppearanceMode {
        switch mode {
        case .day, .night:
            return mode
        case .auto:
            // A cached pair from an earlier day would read as permanent night, so it counts as unknown.
            if let sunrise = sunrise, let sunset = sunset,
               Calendar.current.isDateInToday(sunrise), Calendar.current.isDateInToday(sunset) {
                return (date >= sunrise && date < sunset) ? .day : .night
            }
            let hour = Calendar.current.component(.hour, from: date)
            return (hour >= 6 && hour < 18) ? .day : .night
        }
    }

    static func palette(for mode: AppearanceMode) -> Palette {
        return mode == .day ? day : night
    }

    // 计时模式的稳重橙：clock card 数字、seconds badge 内环和 tile halo 在计时模式下统一用它。
    static let timerOrange = UIColor(hex: 0xD9822B)
    // control 按钮：预览阶段是绿三角，开始计时后是红方块，都放在一个同色淡圆盘里。
    // 白天换成深一档的同色，否则淡绿和淡红在白底上看不清。
    static let timerPlayGreen = UIColor(hex: 0x34D399)
    static let timerPlayGreenDay = UIColor(hex: 0x059669)
    static let timerStopRed = UIColor(hex: 0xF87171)
    static let timerStopRedDay = UIColor(hex: 0xDC2626)
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255.0
        let green = CGFloat((hex >> 8) & 0xFF) / 255.0
        let blue = CGFloat(hex & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue, alpha: alpha)
    }
}
