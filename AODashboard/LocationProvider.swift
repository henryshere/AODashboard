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
        guard let coordinate = LocationProvider.timezoneCoordinates[identifier] else { return nil }
        return LocationResult(latitude: coordinate.0, longitude: coordinate.1, city: nil)
    }

    private static let timezoneCoordinates: [String: (Double, Double)] = [
        "Asia/Shanghai": (31.23, 121.47),
        "Asia/Urumqi": (43.83, 87.62),
        "Asia/Hong_Kong": (22.32, 114.17),
        "Asia/Macau": (22.20, 113.54),
        "Asia/Taipei": (25.03, 121.57),
        "Asia/Tokyo": (35.68, 139.69),
        "Asia/Seoul": (37.57, 126.98),
        "Asia/Singapore": (1.35, 103.82),
        "Asia/Bangkok": (13.76, 100.50),
        "Asia/Jakarta": (-6.21, 106.85),
        "Asia/Kolkata": (22.57, 88.36),
        "Asia/Dubai": (25.20, 55.27),
        "Europe/London": (51.51, -0.13),
        "Europe/Paris": (48.86, 2.35),
        "Europe/Berlin": (52.52, 13.40),
        "Europe/Moscow": (55.76, 37.62),
        "America/New_York": (40.71, -74.01),
        "America/Chicago": (41.88, -87.63),
        "America/Denver": (39.74, -104.99),
        "America/Los_Angeles": (34.05, -118.24),
        "Australia/Sydney": (-33.87, 151.21),
        "Pacific/Auckland": (-36.85, 174.76)
    ]

    var cached: LocationResult? {
        guard let latitude = settings.lastLatitude, let longitude = settings.lastLongitude else { return nil }
        return LocationResult(latitude: latitude, longitude: longitude, city: settings.lastCity)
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
