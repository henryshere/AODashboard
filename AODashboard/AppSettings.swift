import Foundation

enum AppearanceMode: String {
    case auto
    case day
    case night
}

enum BrightnessMode: String {
    case auto
    case schedule
}

final class AppSettings {
    static let shared = AppSettings()

    static let defaultTileKeys: [SensorKey] = [
        .outdoorTemperature,
        .outdoorHumidity,
        .outdoorPM25,
        .outdoorPressure
    ]

    private let defaults = UserDefaults.standard

    private enum Key {
        static let appearance = "ao.appearance"
        static let brightness = "ao.brightness"
        static let tiles = "ao.tiles"
        static let latitude = "ao.lastLatitude"
        static let longitude = "ao.lastLongitude"
        static let city = "ao.lastCity"
        static let sunrise = "ao.lastSunrise"
        static let sunset = "ao.lastSunset"
    }

    // Last successful location fix, city name and sunrise/sunset pair, so a failed refresh can
    // still request weather and pick the right appearance.
    var lastLatitude: Double? {
        get { return defaults.object(forKey: Key.latitude) as? Double }
        set { defaults.set(newValue, forKey: Key.latitude) }
    }

    var lastLongitude: Double? {
        get { return defaults.object(forKey: Key.longitude) as? Double }
        set { defaults.set(newValue, forKey: Key.longitude) }
    }

    var lastCity: String? {
        get { return defaults.string(forKey: Key.city) }
        set { defaults.set(newValue, forKey: Key.city) }
    }

    var lastSunrise: Date? {
        get { return defaults.object(forKey: Key.sunrise) as? Date }
        set { defaults.set(newValue, forKey: Key.sunrise) }
    }

    var lastSunset: Date? {
        get { return defaults.object(forKey: Key.sunset) as? Date }
        set { defaults.set(newValue, forKey: Key.sunset) }
    }

    var appearanceMode: AppearanceMode {
        get {
            let raw = defaults.string(forKey: Key.appearance) ?? ""
            return AppearanceMode(rawValue: raw) ?? .auto
        }
        set {
            defaults.set(newValue.rawValue, forKey: Key.appearance)
        }
    }

    var brightnessMode: BrightnessMode {
        get {
            let raw = defaults.string(forKey: Key.brightness) ?? ""
            return BrightnessMode(rawValue: raw) ?? .auto
        }
        set {
            defaults.set(newValue.rawValue, forKey: Key.brightness)
        }
    }

    var tileKeys: [SensorKey] {
        get {
            let raw = defaults.stringArray(forKey: Key.tiles) ?? []
            let keys = raw.compactMap { SensorKey(rawValue: $0) }
            guard keys.count == 4, Set(keys).count == 4 else {
                return AppSettings.defaultTileKeys
            }
            return keys
        }
        set {
            let keys = Array(newValue.prefix(4))
            defaults.set(keys.map { $0.rawValue }, forKey: Key.tiles)
        }
    }

    func resetTiles() {
        tileKeys = AppSettings.defaultTileKeys
    }
}
