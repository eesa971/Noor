import Foundation
import CoreLocation
import UserNotifications
import Adhan

struct MethodOption: Identifiable {
    let key: String
    let label: String
    var id: String { key }
}

enum PrayerEngine {
    static let methods = [
        MethodOption(key: "dubai", label: "UAE"),
        MethodOption(key: "ummAlQura", label: "Umm al-Qura"),
        MethodOption(key: "mwl", label: "Muslim World League"),
        MethodOption(key: "isna", label: "ISNA (North America)"),
        MethodOption(key: "egyptian", label: "Egyptian"),
        MethodOption(key: "karachi", label: "Karachi")
    ]

    static func params(method: String, madhab: String) -> CalculationParameters {
        var p: CalculationParameters
        switch method {
        case "ummAlQura": p = CalculationMethod.ummAlQura.params
        case "mwl": p = CalculationMethod.muslimWorldLeague.params
        case "isna": p = CalculationMethod.northAmerica.params
        case "egyptian": p = CalculationMethod.egyptian.params
        case "karachi": p = CalculationMethod.karachi.params
        default: p = CalculationMethod.dubai.params
        }
        p.madhab = (madhab == "hanafi") ? .hanafi : .shafi
        return p
    }

    static func times(on day: Date, coord: CLLocationCoordinate2D, params: CalculationParameters) -> PrayerTimes? {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: day)
        return PrayerTimes(coordinates: Coordinates(latitude: coord.latitude, longitude: coord.longitude),
                           date: comps, calculationParameters: params)
    }
}

/// Schedules local adhan-time notifications for the next ~12 days (iOS allows 64 pending).
enum Notifier {
    static func schedule(coord: CLLocationCoordinate2D, params: CalculationParameters) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            center.removeAllPendingNotificationRequests()
            let cal = Calendar.current
            for d in 0..<12 {
                guard let day = cal.date(byAdding: .day, value: d, to: Date()),
                      let t = PrayerEngine.times(on: day, coord: coord, params: params) else { continue }
                let list: [(String, Date)] = [("Fajr", t.fajr), ("Dhuhr", t.dhuhr), ("Asr", t.asr), ("Maghrib", t.maghrib), ("Isha", t.isha)]
                for (name, date) in list where date > Date() {
                    let content = UNMutableNotificationContent()
                    content.title = name
                    content.body = "It's time for \(name) prayer"
                    content.sound = .default
                    let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                    let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                    center.add(UNNotificationRequest(identifier: "\(name)-\(d)", content: content, trigger: trigger))
                }
            }
        }
    }
}
