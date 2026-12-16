import SwiftUI
import WidgetKit
import ActivityKit

private let gold = Color(red: 0.62, green: 0.47, blue: 0.20)

private func window(_ end: Date) -> ClosedRange<Date> {
    let n = Date()
    return n...max(n, end)
}

private func icon(_ name: String) -> String {
    switch name {
    case "Fajr": return "moon.haze.fill"
    case "Dhuhr": return "sun.max.fill"
    case "Asr": return "sun.min.fill"
    case "Maghrib": return "sunset.fill"
    default: return "moon.fill"
    }
}

@main
struct NoorWidgetsBundle: WidgetBundle {
    var body: some Widget { PrayerLiveActivity() }
}

struct PrayerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerActivityAttributes.self) { context in
            PrayerLockScreen(state: context.state, stale: context.isStale, city: context.attributes.city)
                .activityBackgroundTint(Color(red: 0.09, green: 0.11, blue: 0.14))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let s = context.state
            let stale = context.isStale
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: icon(s.prayerName)).font(.title).foregroundStyle(gold)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(s.prayerTime, style: .time).font(.title3.bold())
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(stale ? "Time for \(s.prayerName)" : "Next: \(s.prayerName)").font(.headline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if stale {
                        Text("Open Noor to update").font(.caption).foregroundStyle(.secondary)
                    } else {
                        VStack(spacing: 6) {
                            Text(timerInterval: window(s.prayerTime), countsDown: true)
                                .font(.system(size: 30, weight: .bold)).monospacedDigit()
                                .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                            ProgressView(timerInterval: s.previousTime...max(s.previousTime, s.prayerTime), countsDown: false) {
                                EmptyView()
                            } currentValueLabel: { EmptyView() }
                            .tint(gold)
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: icon(s.prayerName)).foregroundStyle(gold)
            } compactTrailing: {
                if stale {
                    Text("Now").font(.caption.bold())
                } else {
                    Text(timerInterval: window(s.prayerTime), countsDown: true)
                        .monospacedDigit().frame(maxWidth: 54).multilineTextAlignment(.trailing)
                }
            } minimal: {
                Image(systemName: icon(s.prayerName)).foregroundStyle(gold)
            }
            .keylineTint(gold)
        }
    }
}

struct PrayerLockScreen: View {
    let state: PrayerActivityAttributes.ContentState
    let stale: Bool
    let city: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon(state.prayerName)).font(.system(size: 30)).foregroundStyle(gold).frame(width: 44)
            VStack(alignment: .leading, spacing: 5) {
                Text(stale ? "Time for \(state.prayerName)" : "Next: \(state.prayerName)").font(.headline)
                Text(city).font(.caption).foregroundStyle(.white.opacity(0.65))
                if !stale {
                    ProgressView(timerInterval: state.previousTime...max(state.previousTime, state.prayerTime), countsDown: false) {
                        EmptyView()
                    } currentValueLabel: { EmptyView() }
                    .tint(gold)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                if stale {
                    Text(state.prayerTime, style: .time).font(.title3.bold())
                } else {
                    Text(timerInterval: window(state.prayerTime), countsDown: true)
                        .font(.system(size: 26, weight: .bold)).monospacedDigit()
                        .multilineTextAlignment(.trailing).frame(maxWidth: 110, alignment: .trailing)
                    Text(state.prayerTime, style: .time).font(.caption).foregroundStyle(.white.opacity(0.65))
                }
            }
        }
        .foregroundStyle(.white)
        .padding(16)
    }
}
