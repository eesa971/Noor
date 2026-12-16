import ActivityKit
import Foundation

/// Starts/updates/ends the prayer Live Activity. iOS only lets an app start one while it's in the foreground.
enum LiveActivityManager {
    static func update(name: String, time: Date, prev: Date, city: String) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let state = PrayerActivityAttributes.ContentState(prayerName: name, prayerTime: time, previousTime: prev)
        let content = ActivityContent(state: state, staleDate: time)

        if let existing = Activity<PrayerActivityAttributes>.activities.first {
            if existing.content.state == state { return }
            Task { await existing.update(content) }
        } else {
            _ = try? Activity.request(attributes: PrayerActivityAttributes(city: city), content: content, pushType: nil)
        }
    }

    static func end() {
        Task {
            for a in Activity<PrayerActivityAttributes>.activities {
                await a.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
