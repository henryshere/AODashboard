import Foundation
import CoreLocation

struct LocationResult {
    let latitude: Double
    let longitude: Double
    let city: String?
}

// One-shot GPS fix plus a reverse-geocoded city name. The wall iPad never tracks continuously:
// the dashboard asks for a fix when it refreshes outdoor data, and the last good coordinate and
// city are cached so a failed fix does not blank the outdoor tiles.
final class LocationProvider: NSObject, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private let settings = AppSettings.shared
    private var completion: ((LocationResult?) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    // Last resort when there is neither a fix nor a cached coordinate: approximate the location from
    // the device time zone. The result is never written to the cache, so a later real fix replaces it.
    static func timezoneFallback() -> LocationResult? {
        let identifier = TimeZone.current.identifier
        guard let entry = LocationProvider.timezonePlaces[identifier] else { return nil }
        return LocationResult(latitude: entry.latitude, longitude: entry.longitude, city: entry.city)
    }

    private struct TimezonePlace {
        let latitude: Double
        let longitude: Double
        let city: String
    }

    private static let timezonePlaces: [String: TimezonePlace] = [
        "Asia/Shanghai": TimezonePlace(latitude: 31.23, longitude: 121.47, city: "上海"),
        "Asia/Urumqi": TimezonePlace(latitude: 43.83, longitude: 87.62, city: "乌鲁木齐"),
        "Asia/Hong_Kong": TimezonePlace(latitude: 22.32, longitude: 114.17, city: "香港"),
        "Asia/Macau": TimezonePlace(latitude: 22.20, longitude: 113.54, city: "澳门"),
        "Asia/Taipei": TimezonePlace(latitude: 25.03, longitude: 121.57, city: "台北"),
        "Asia/Tokyo": TimezonePlace(latitude: 35.68, longitude: 139.69, city: "东京"),
        "Asia/Seoul": TimezonePlace(latitude: 37.57, longitude: 126.98, city: "首尔"),
        "Asia/Singapore": TimezonePlace(latitude: 1.35, longitude: 103.82, city: "新加坡"),
        "Asia/Bangkok": TimezonePlace(latitude: 13.76, longitude: 100.50, city: "曼谷"),
        "Asia/Jakarta": TimezonePlace(latitude: -6.21, longitude: 106.85, city: "雅加达"),
        "Asia/Kolkata": TimezonePlace(latitude: 22.57, longitude: 88.36, city: "加尔各答"),
        "Asia/Dubai": TimezonePlace(latitude: 25.20, longitude: 55.27, city: "迪拜"),
        "Europe/London": TimezonePlace(latitude: 51.51, longitude: -0.13, city: "伦敦"),
        "Europe/Paris": TimezonePlace(latitude: 48.86, longitude: 2.35, city: "巴黎"),
        "Europe/Berlin": TimezonePlace(latitude: 52.52, longitude: 13.40, city: "柏林"),
        "Europe/Moscow": TimezonePlace(latitude: 55.76, longitude: 37.62, city: "莫斯科"),
        "America/New_York": TimezonePlace(latitude: 40.71, longitude: -74.01, city: "纽约"),
        "America/Chicago": TimezonePlace(latitude: 41.88, longitude: -87.63, city: "芝加哥"),
        "America/Denver": TimezonePlace(latitude: 39.74, longitude: -104.99, city: "丹佛"),
        "America/Los_Angeles": TimezonePlace(latitude: 34.05, longitude: -118.24, city: "洛杉矶"),
        "Australia/Sydney": TimezonePlace(latitude: -33.87, longitude: 151.21, city: "悉尼"),
        "Pacific/Auckland": TimezonePlace(latitude: -36.85, longitude: 174.76, city: "奥克兰")
    ]

    var cached: LocationResult? {
        guard let latitude = settings.lastLatitude, let longitude = settings.lastLongitude else { return nil }
        return LocationResult(latitude: latitude, longitude: longitude, city: settings.lastCity)
    }

    /// 已有一次定位在飞；此时再来的请求会被丢弃，所以长按刷新要先看这里。
    var isBusy: Bool {
        return completion != nil
    }

    func request(completion: @escaping (LocationResult?) -> Void) {
        // A fix already in flight keeps its callback; an overlapping request is dropped rather than
        // overwriting it, which would strand the first caller.
        guard self.completion == nil else { return }
        guard CLLocationManager.locationServicesEnabled() else {
            completion(nil)
            return
        }

        switch CLLocationManager.authorizationStatus() {
        case .notDetermined:
            self.completion = completion
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            completion(nil)
        default:
            self.completion = completion
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            if completion != nil {
                manager.requestLocation()
            }
        case .denied, .restricted:
            finish(nil)
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            finish(nil)
            return
        }
        let coordinate = location.coordinate
        settings.lastLatitude = coordinate.latitude
        settings.lastLongitude = coordinate.longitude

        // Reverse geocoding is rate limited, so only redo it when the fix actually moved.
        if let cached = cached, let city = cached.city, distance(from: location, to: cached) < 1000 {
            finish(LocationResult(latitude: coordinate.latitude, longitude: coordinate.longitude, city: city))
            return
        }
        reverseGeocode(location, coordinate: coordinate)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(nil)
    }

    private func reverseGeocode(_ location: CLLocation, coordinate: CLLocationCoordinate2D) {
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            guard let self = self else { return }
            let city = LocationProvider.cityName(from: placemarks?.first) ?? self.settings.lastCity
            if let city = city {
                self.settings.lastCity = city
            }
            self.finish(LocationResult(latitude: coordinate.latitude, longitude: coordinate.longitude, city: city))
        }
    }

    private func distance(from location: CLLocation, to cached: LocationResult) -> CLLocationDistance {
        let other = CLLocation(latitude: cached.latitude, longitude: cached.longitude)
        return location.distance(from: other)
    }

    private static func cityName(from placemark: CLPlacemark?) -> String? {
        guard let placemark = placemark else { return nil }
        let locality = placemark.locality
        let district = placemark.subLocality ?? placemark.subAdministrativeArea
        if let locality = locality, let district = district, district != locality {
            return "\(locality)·\(district)"
        }
        return locality ?? district
    }

    private func finish(_ result: LocationResult?) {
        let completion = self.completion
        self.completion = nil
        completion?(result)
    }
}
