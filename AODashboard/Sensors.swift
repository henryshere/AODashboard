import Foundation

enum SensorKey: String, CaseIterable {
    case indoorTemperature
    case indoorHumidity
    case indoorPM25
    case indoorCO2
    case outdoorTemperature
    case outdoorHumidity
    case outdoorPM25
    case outdoorPressure

    var title: String {
        switch self {
        case .indoorTemperature: return "室内温度"
        case .indoorHumidity: return "室内湿度"
        case .indoorPM25: return "室内PM2.5"
        case .indoorCO2: return "室内CO₂"
        case .outdoorTemperature: return "室外温度"
        case .outdoorHumidity: return "室外湿度"
        case .outdoorPM25: return "室外PM2.5"
        case .outdoorPressure: return "室外气压"
        }
    }

    var unit: String {
        switch self {
        case .indoorTemperature, .outdoorTemperature: return "°C"
        case .indoorHumidity, .outdoorHumidity: return "%"
        case .indoorPM25, .outdoorPM25: return "µg/m³"
        case .indoorCO2: return "ppm"
        case .outdoorPressure: return "hPa"
        }
    }

    var decimals: Int {
        switch self {
        case .indoorTemperature, .outdoorTemperature: return 1
        default: return 0
        }
    }

    var isOutdoor: Bool {
        switch self {
        case .outdoorTemperature, .outdoorHumidity, .outdoorPM25, .outdoorPressure:
            return true
        default:
            return false
        }
    }

    // Temperature, humidity and PM2.5 flip to their indoor/outdoor counterpart. 室内CO₂ and 室外气压
    // are the two leftover keys — there is no outdoor CO₂ and no indoor pressure — so they are
    // paired with each other. That pairing is what keeps all eight keys reachable by a tap now
    // that the picker is gone.
    var counterpart: SensorKey? {
        switch self {
        case .indoorTemperature: return .outdoorTemperature
        case .indoorHumidity: return .outdoorHumidity
        case .indoorPM25: return .outdoorPM25
        case .outdoorTemperature: return .indoorTemperature
        case .outdoorHumidity: return .indoorHumidity
        case .outdoorPM25: return .indoorPM25
        case .indoorCO2: return .outdoorPressure
        case .outdoorPressure: return .indoorCO2
        }
    }

    func formatted(_ value: Double?) -> String {
        guard let value = value else { return "--" }
        if decimals == 0 {
            return String(format: "%.0f", value)
        }
        return String(format: "%.\(decimals)f", value)
    }

    // Every key has a caption. A tile whose source is offline shows none at all rather than a
    // half-filled row, which is why the indoor captions only appear once the bridge exists.
    func caption(_ snapshot: EnvironmentSnapshot?) -> String? {
        guard let snapshot = snapshot, snapshot.isOnline(for: self) else { return nil }
        switch self {
        case .indoorTemperature:
            return SensorKey.highLow(snapshot.indoorTempHigh, snapshot.indoorTempLow, suffix: "°", decimals: 1)
        case .outdoorTemperature:
            return SensorKey.highLow(snapshot.outdoorTempHigh, snapshot.outdoorTempLow, suffix: "°", decimals: 1)
        case .indoorHumidity:
            return SensorKey.highLow(snapshot.indoorHumidityHigh, snapshot.indoorHumidityLow, suffix: "%", decimals: 0)
        case .outdoorHumidity:
            return snapshot.city ?? "--"
        case .indoorPM25:
            return SensorKey.maximum(snapshot.indoorPM25Max, unit: "µg/m³")
        case .outdoorPM25:
            guard let direction = snapshot.windDirection, let scale = snapshot.windScale else { return "--" }
            return "\(direction)风 \(scale)级"
        case .indoorCO2:
            return SensorKey.maximum(snapshot.indoorCO2Max, unit: "ppm")
        case .outdoorPressure:
            guard let uv = snapshot.uvIndex else { return "--" }
            return "紫外线 \(SensorKey.uvLevel(uv))"
        }
    }

    private static func highLow(_ high: Double?, _ low: Double?, suffix: String, decimals: Int) -> String {
        let format = "%.\(decimals)f"
        let highText = high.map { String(format: format, $0) } ?? "--"
        let lowText = low.map { String(format: format, $0) } ?? "--"
        return "高 \(highText)\(suffix) · 低 \(lowText)\(suffix)"
    }

    private static func maximum(_ value: Double?, unit: String) -> String {
        guard let value = value else { return "--" }
        return "最高 \(String(format: "%.0f", value)) \(unit)"
    }

    static func uvLevel(_ index: Double) -> String {
        if index < 3 { return "低" }
        if index < 6 { return "中等" }
        if index < 8 { return "高" }
        if index < 11 { return "很高" }
        return "极高"
    }
}
