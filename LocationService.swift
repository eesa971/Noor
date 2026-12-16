import Foundation
import CoreLocation

final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    // Defaults to Abu Dhabi until a real location fix arrives
    @Published var coordinate = CLLocationCoordinate2D(latitude: 24.4539, longitude: 54.3773)
    @Published var placeName = "Abu Dhabi"
    @Published var heading: Double = 0

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var lastGeocoded: CLLocation?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.distanceFilter = 1000
        manager.requestWhenInUseAuthorization()
    }

    func refresh() { manager.requestLocation() }

    func startHeading() {
        if CLLocationManager.headingAvailable() {
            manager.headingFilter = 2
            manager.startUpdatingHeading()
        }
    }
    func stopHeading() { manager.stopUpdatingHeading() }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        if m.authorizationStatus == .authorizedWhenInUse || m.authorizationStatus == .authorizedAlways {
            m.startUpdatingLocation()
        }
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        DispatchQueue.main.async { self.coordinate = loc.coordinate }
        if lastGeocoded == nil || loc.distance(from: lastGeocoded!) > 2000 {
            lastGeocoded = loc
            geocoder.reverseGeocodeLocation(loc) { marks, _ in
                guard let p = marks?.first else { return }
                let name = [p.subLocality, p.locality].compactMap { $0 }.joined(separator: ", ")
                if !name.isEmpty { DispatchQueue.main.async { self.placeName = name } }
            }
        }
    }

    func locationManager(_ m: CLLocationManager, didUpdateHeading h: CLHeading) {
        heading = h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
    }

    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
}
