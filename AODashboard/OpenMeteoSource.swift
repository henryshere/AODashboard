import Foundation

struct OutdoorReading {
    var values: [SensorKey: Double] = [:]
    var tempHigh: Double?
    var tempLow: Double?
    var windDirection: String?
    var windScale: Int?
    var uvIndex: Double?
    var sunrise: Date?
    var sunset: Date?
}

// Direct Open-Meteo client. The iPad talks to the public API itself; no Mac bridge is involved for
// outdoor readings. The forecast request carries every metric except PM2.5, which lives in the
// separate air-quality endpoint. A failed air-quality request leaves only PM2.5 empty while the
// rest of the outdoor readings stay valid.
final class OpenMeteoSource {

    private let session: URLSession

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 30
        session = URLSession(configuration: configuration)
    }

    func fetch(latitude: Double, longitude: Double, completion: @escaping (OutdoorReading?) -> Void) {
        guard let forecastURL = OpenMeteoSource.forecastURL(latitude: latitude, longitude: longitude),
              let airURL = OpenMeteoSource.airQualityURL(latitude: latitude, longitude: longitude) else {
            completion(nil)
            return
        }

        var forecastJSON: [String: Any]?
        var airJSON: [String: Any]?
        let group = DispatchGroup()

        group.enter()
        session.dataTask(with: forecastURL) { data, response, error in
            forecastJSON = OpenMeteoSource.jsonObject(data, response, error)
            group.leave()
        }.resume()

        group.enter()
        session.dataTask(with: airURL) { data, response, error in
            airJSON = OpenMeteoSource.jsonObject(data, response, error)
            group.leave()
        }.resume()

        group.notify(queue: .main) {
            guard let forecastJSON = forecastJSON,
                  let reading = OpenMeteoSource.makeReading(forecast: forecastJSON, air: airJSON) else {
                completion(nil)
                return
            }
            completion(reading)
        }
    }

    // MARK: - URLs

    private static func forecastURL(latitude: Double, longitude: Double) -> URL? {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m,surface_pressure,wind_direction_10m,wind_speed_10m,uv_index"),
            URLQueryItem(name: "daily", value: "temperature_2m_max,temperature_2m_min,sunrise,sunset"),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        return components?.url
    }

    private static func airQualityURL(latitude: Double, longitude: Double) -> URL? {
        var components = URLComponents(string: "https://air-quality-api.open-meteo.com/v1/air-quality")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current", value: "pm2_5"),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        return components?.url
    }

    // MARK: - Parsing

    private static func jsonObject(_ data: Data?, _ response: URLResponse?, _ error: Error?) -> [String: Any]? {
        guard error == nil,
              let data = data,
              let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let object = try? JSONSerialization.jsonObject(with: data),
              let dictionary = object as? [String: Any] else {
            return nil
        }
        return dictionary
    }

    private static func makeReading(forecast: [String: Any], air: [String: Any]?) -> OutdoorReading? {
        guard let current = forecast["current"] as? [String: Any] else { return nil }
        let offset = (forecast["utc_offset_seconds"] as? NSNumber)?.intValue ?? 0

        var reading = OutdoorReading()
        reading.values[.outdoorTemperature] = double(current["temperature_2m"])
        reading.values[.outdoorHumidity] = double(current["relative_humidity_2m"])
        reading.values[.outdoorPressure] = double(current["surface_pressure"])
        reading.uvIndex = double(current["uv_index"])

        if let direction = double(current["wind_direction_10m"]) {
            reading.windDirection = compassName(fromDegrees: direction)
        }
        if let speed = double(current["wind_speed_10m"]) {
            reading.windScale = beaufortScale(fromKilometresPerHour: speed)
        }

        if let daily = forecast["daily"] as? [String: Any] {
            reading.tempHigh = firstDouble(daily["temperature_2m_max"])
            reading.tempLow = firstDouble(daily["temperature_2m_min"])
            reading.sunrise = firstLocalDate(daily["sunrise"], utcOffsetSeconds: offset)
            reading.sunset = firstLocalDate(daily["sunset"], utcOffsetSeconds: offset)
        }

        if let airCurrent = air?["current"] as? [String: Any], let pm25 = double(airCurrent["pm2_5"]) {
            reading.values[.outdoorPM25] = pm25
        }

        return reading
    }

    private static func double(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        if let string = value as? String { return Double(string) }
        return nil
    }

    private static func firstDouble(_ value: Any?) -> Double? {
        guard let list = value as? [Any] else { return nil }
        return double(list.first)
    }

    private static func firstLocalDate(_ value: Any?, utcOffsetSeconds: Int) -> Date? {
        guard let list = value as? [String], let first = list.first else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: utcOffsetSeconds)
        return formatter.date(from: first)
    }

    // MARK: - Conversions

    static func beaufortScale(fromKilometresPerHour speed: Double) -> Int {
        let thresholds: [Double] = [1, 6, 12, 20, 29, 39, 50, 62, 75, 89, 103, 118]
        for (level, threshold) in thresholds.enumerated() where speed < threshold {
            return level
        }
        return 12
    }

    static func compassName(fromDegrees degrees: Double) -> String {
        let names = ["北", "东北", "东", "东南", "南", "西南", "西", "西北"]
        let normalized = (degrees.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        let index = Int(((normalized + 22.5) / 45.0).rounded(.down)) % names.count
        return names[index]
    }
}
