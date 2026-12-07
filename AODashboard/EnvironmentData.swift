import Foundation

// A snapshot only ever holds values that were actually fetched. A source that failed contributes
// no values at all, so a tile can never show a stale or invented number: it renders the
// placeholder and the failure glow instead. There is no demo source any more.
struct EnvironmentSnapshot {
    var values: [SensorKey: Double] = [:]
    var timestamp: Date
    var indoorOnline: Bool
    var outdoorOnline: Bool
    var indoorTempHigh: Double?
    var indoorTempLow: Double?
    var indoorHumidityHigh: Double?
    var indoorHumidityLow: Double?
    var indoorPM25Max: Double?
    var indoorCO2Max: Double?
    var outdoorTempHigh: Double?
    var outdoorTempLow: Double?
    var windDirection: String?
    var windScale: Int?
    var uvIndex: Double?
    var city: String?
    var sunrise: Date?
    var sunset: Date?

    func isOnline(for key: SensorKey) -> Bool {
        return key.isOutdoor ? outdoorOnline : indoorOnline
    }

    // Both sources failed, or the outdoor source could not be reached. Indoor readings have no
    // source at all until the Mac bridge client exists, so indoor is always offline.
    static func offline(date: Date = Date(), city: String? = nil, sunrise: Date? = nil, sunset: Date? = nil) -> EnvironmentSnapshot {
        return EnvironmentSnapshot(
            timestamp: date,
            indoorOnline: false,
            outdoorOnline: false,
            city: city,
            sunrise: sunrise,
            sunset: sunset
        )
    }
}
