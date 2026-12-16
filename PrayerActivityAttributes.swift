import ActivityKit
import Foundation

/// Shared by the app and the widget extension.
struct PrayerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var prayerName: String
        var prayerTime: Date
        var previousTime: Date
    }
    var city: String
}
