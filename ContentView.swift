import SwiftUI

enum NoorTab: String, CaseIterable, Identifiable {
    case times, quran, tasbeeh, qibla
    var id: String { rawValue }
    var title: String {
        switch self {
        case .times: return "Times"
        case .quran: return "Quran"
        case .tasbeeh: return "Tasbeeh"
        case .qibla: return "Qibla"
        }
    }
    var icon: String {
        switch self {
        case .times: return "clock.fill"
        case .quran: return "book.fill"
        case .tasbeeh: return "hands.sparkles.fill"
        case .qibla: return "safari.fill"
        }
    }
}

struct ContentView: View {
    @StateObject private var location = LocationService()
    @StateObject private var tasbeeh = TasbeehStore()
    @StateObject private var audio = QuranAudio()
    @State private var tab: NoorTab = .times

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .times:
                    PrayerTimesView(openQibla: {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { tab = .qibla }
                    })
                case .quran: QuranView()
                case .tasbeeh: TasbeehView()
                case .qibla: QiblaView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 8) {
                MiniPlayer()
                GlassTabBar(selection: $tab)
            }
            .frame(maxWidth: 520)
            .padding(.horizontal, 18)
            .padding(.bottom, 6)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: audio.surah?.number)
        }
        .environmentObject(location)
        .environmentObject(tasbeeh)
        .environmentObject(audio)
        .tint(Theme.gold)
    }
}
