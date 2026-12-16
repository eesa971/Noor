import SwiftUI
import Combine
import Adhan

struct PrayerTimesView: View {
    var openQibla: () -> Void
    @EnvironmentObject var loc: LocationService
    @EnvironmentObject var audio: QuranAudio
    @AppStorage("method") private var method = "dubai"
    @AppStorage("madhab") private var madhab = "shafi"
    @State private var dayOffset = 0
    @State private var showSettings = false
    @AppStorage("liveActivityEnabled") private var liveOn = true
    @Environment(\.scenePhase) private var scenePhase

    static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "hh:mm a"
        return f
    }()

    private var params: CalculationParameters { PrayerEngine.params(method: method, madhab: madhab) }
    private var selectedDay: Date { Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) ?? Date() }
    private var scheduleKey: String {
        "\(method)\(madhab)\(Int(loc.coordinate.latitude * 10))\(Int(loc.coordinate.longitude * 10))"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                header
                hero
                locationPill
                timesCard
                HStack(spacing: 12) { qiblaCard; mosqueCard }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, Theme.barInset + (audio.surah != nil ? 70 : 0))
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(SkyBackground().ignoresSafeArea())
        .sheet(isPresented: $showSettings) { SettingsView() }
        .task(id: scheduleKey) { Notifier.schedule(coord: loc.coordinate, params: params) }
        .onAppear { refreshLiveActivity() }
        .onChange(of: scenePhase) { _, _ in refreshLiveActivity() }
        .onChange(of: liveOn) { _, _ in refreshLiveActivity() }
        .onChange(of: scheduleKey) { _, _ in refreshLiveActivity() }
        .onReceive(Timer.publish(every: 20, on: .main, in: .common).autoconnect()) { _ in refreshLiveActivity() }
    }

    private func refreshLiveActivity() {
        guard scenePhase == .active else { return }
        guard liveOn else { LiveActivityManager.end(); return }
        if let n = nextInfo(now: Date()) {
            LiveActivityManager.update(name: n.name, time: n.time, prev: n.prev, city: loc.placeName)
        }
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Button { showSettings = true } label: { circleIcon("gearshape") }
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: "moon.stars.fill").foregroundStyle(Theme.gold)
                Text("Noor").font(.system(size: 24, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
            }
            Spacer()
            ShareLink(item: shareText) { circleIcon("square.and.arrow.up") }
        }
        .padding(.top, 8)
    }

    private func circleIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 19))
            .foregroundStyle(Theme.ink)
            .frame(width: 46, height: 46)
            .noorGlass(Circle(), interactive: true)
    }

    private var shareText: String {
        if let n = nextInfo(now: Date()) { return "Next prayer: \(n.name) at \(Self.fmt.string(from: n.time)) — via Noor" }
        return "Noor"
    }

    // MARK: Hero

    private var hero: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let info = nextInfo(now: ctx.date)
            let progress: Double = info.map {
                min(max(ctx.date.timeIntervalSince($0.prev) / max($0.time.timeIntervalSince($0.prev), 1), 0), 1)
            } ?? 0

            ZStack {
                MosqueBackdrop()
                    .frame(maxHeight: .infinity, alignment: .bottom)

                ZStack {
                    SkyArc(progress: progress)
                    VStack(spacing: 2) {
                        Text("Next salah").font(.system(size: 19, weight: .medium))
                        Text(info?.name ?? "—").font(.system(size: 30, weight: .bold))
                        Text(info.map { Self.fmt.string(from: $0.time) } ?? "--")
                            .font(.system(size: 50, weight: .heavy))
                            .minimumScaleFactor(0.6).lineLimit(1)
                        Text("Remaining time for salah").font(.system(size: 16, weight: .medium))
                        Text(countdown(to: info?.time, now: ctx.date))
                            .font(.system(size: 32, weight: .bold)).monospacedDigit()
                    }
                    .foregroundStyle(Theme.ink)
                    .frame(width: 262, height: 262)
                    .noorGlass(Circle())
                }
                .frame(width: 330, height: 330)
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .frame(height: 390)
        }
    }

    private func countdown(to d: Date?, now: Date) -> String {
        guard let d else { return "--:--:--" }
        let s = max(0, Int(d.timeIntervalSince(now)))
        return String(format: "%02d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }

    // MARK: Location + times

    private var locationPill: some View {
        Button { loc.refresh() } label: {
            HStack(spacing: 12) {
                Image(systemName: "mappin.circle.fill").font(.system(size: 26)).foregroundStyle(Theme.gold)
                Text(loc.placeName).font(.system(size: 18, weight: .medium)).foregroundStyle(Theme.ink).lineLimit(1)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .noorGlass(Capsule(), interactive: true)
        }
    }

    private var timesCard: some View {
        TimelineView(.everyMinute) { ctx in
            let t = PrayerEngine.times(on: selectedDay, coord: loc.coordinate, params: params)
            let next = dayOffset == 0 ? nextInfo(now: ctx.date)?.name : nil
            VStack(spacing: 10) {
                dateRow
                HStack(alignment: .top, spacing: 8) {
                    VStack(spacing: 6) {
                        row("Fajr", "moon.haze.fill", t?.fajr, next == "Fajr")
                        row("Shurooq", "sunrise.fill", t?.sunrise, false)
                        row("Dhuhr", "sun.max.fill", t?.dhuhr, next == "Dhuhr")
                    }
                    VStack(spacing: 6) {
                        row("Asr", "sun.min.fill", t?.asr, next == "Asr")
                        row("Maghrib", "sunset.fill", t?.maghrib, next == "Maghrib")
                        row("Isha", "moon.fill", t?.isha, next == "Isha")
                    }
                }
            }
            .padding(12)
            .noorGlass(RoundedRectangle(cornerRadius: 30, style: .continuous))
        }
    }

    private var dateRow: some View {
        HStack {
            Image(systemName: "calendar").font(.system(size: 24)).foregroundStyle(Theme.gold)
            Spacer()
            Button { dayOffset -= 1 } label: { Image(systemName: "chevron.left").foregroundStyle(Theme.ink) }
            VStack(spacing: 2) {
                Text(Self.weekday(selectedDay)).font(.system(size: 20, weight: .medium))
                Text(Self.dateString(selectedDay)).font(.system(size: 15))
                Text(Self.hijri(selectedDay)).font(.system(size: 12)).foregroundStyle(.secondary)
            }
            .foregroundStyle(Theme.ink)
            .frame(minWidth: 140)
            Button { dayOffset += 1 } label: { Image(systemName: "chevron.right").foregroundStyle(Theme.ink) }
            Spacer()
            Image(systemName: Self.moonSymbol(selectedDay)).font(.system(size: 30)).foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 6).padding(.vertical, 8)
    }

    private func row(_ name: String, _ icon: String, _ date: Date?, _ highlight: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 19)).frame(width: 26)
            Text(name).font(.system(size: 15, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            Text(date.map { Self.fmt.string(from: $0) } ?? "--")
                .font(.system(size: 13)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 7)
        .frame(height: 50)
        .background {
            if highlight {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(red: 0.55, green: 0.72, blue: 0.87).opacity(0.65))
            }
        }
    }

    // MARK: Bottom cards

    private var qiblaCard: some View {
        Button(action: openQibla) {
            HStack {
                Image(systemName: "location.north.circle.fill").font(.system(size: 44)).foregroundStyle(Theme.gold)
                Text("Qibla").font(.system(size: 20, weight: .bold)).foregroundStyle(Theme.ink)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(Theme.ink)
            }
            .padding(16).frame(maxWidth: .infinity).frame(height: 110)
            .noorGlass(RoundedRectangle(cornerRadius: 28, style: .continuous), interactive: true)
        }
    }

    private var mosqueCard: some View {
        Link(destination: URL(string: "https://maps.apple.com/?q=mosque")!) {
            HStack {
                Image(systemName: "building.columns.fill").font(.system(size: 36)).foregroundStyle(Theme.gold)
                Text("Search Mosque").font(.system(size: 17, weight: .bold)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(Theme.ink)
            }
            .padding(16).frame(maxWidth: .infinity).frame(height: 110)
            .noorGlass(RoundedRectangle(cornerRadius: 28, style: .continuous), interactive: true)
        }
    }

    // MARK: Logic

    private func salah(on day: Date) -> [(name: String, date: Date)] {
        guard let t = PrayerEngine.times(on: day, coord: loc.coordinate, params: params) else { return [] }
        return [("Fajr", t.fajr), ("Dhuhr", t.dhuhr), ("Asr", t.asr), ("Maghrib", t.maghrib), ("Isha", t.isha)]
    }

    private func nextInfo(now: Date) -> (name: String, time: Date, prev: Date)? {
        let cal = Calendar.current
        guard let y = cal.date(byAdding: .day, value: -1, to: now),
              let tm = cal.date(byAdding: .day, value: 1, to: now) else { return nil }
        let all = salah(on: y) + salah(on: now) + salah(on: tm)
        guard let i = all.firstIndex(where: { $0.date > now }), i > 0 else { return nil }
        return (all[i].name, all[i].date, all[i - 1].date)
    }

    static func weekday(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en"); f.dateFormat = "EEEE"; return f.string(from: d)
    }
    static func dateString(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en"); f.dateFormat = "d , MMM , yyyy"; return f.string(from: d)
    }
    static func hijri(_ d: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = Locale(identifier: "en")
        f.dateFormat = "d MMMM yyyy"
        return f.string(from: d)
    }
    static func moonSymbol(_ d: Date) -> String {
        let names = ["moonphase.new.moon", "moonphase.waxing.crescent", "moonphase.first.quarter", "moonphase.waxing.gibbous",
                     "moonphase.full.moon", "moonphase.waning.gibbous", "moonphase.last.quarter", "moonphase.waning.crescent"]
        let synodic = 29.530588853
        let ref = Date(timeIntervalSince1970: 947182440) // new moon: 2000-01-06 18:14 UTC
        let days = d.timeIntervalSince(ref) / 86400
        let frac = ((days.truncatingRemainder(dividingBy: synodic)) + synodic).truncatingRemainder(dividingBy: synodic) / synodic
        return names[Int((frac * 8).rounded()) % 8]
    }
}

struct MosqueBackdrop: View {
    var body: some View {
        // Drop your own mosque image named "mosque.png" into the Noor folder to replace the placeholder.
        if UIImage(named: "mosque") != nil {
            Image("mosque").resizable().scaledToFit()
        } else {
            Image(systemName: "building.columns.fill").resizable().scaledToFit()
                .foregroundStyle(Theme.sand).padding(.horizontal, 36)
        }
    }
}

struct SkyArc: View {
    let progress: Double
    var body: some View {
        GeometryReader { g in
            let r = min(g.size.width, g.size.height) / 2 - 10
            let c = CGPoint(x: g.size.width / 2, y: g.size.height / 2)
            let angle = Angle.degrees(160 + 220 * progress).radians
            ZStack {
                Circle()
                    .trim(from: 0, to: 220.0 / 360.0)
                    .stroke(.white.opacity(0.6), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .frame(width: r * 2, height: r * 2)
                    .rotationEffect(.degrees(160))
                    .position(c)
                Circle().fill(.white).frame(width: 34, height: 34)
                    .shadow(color: .black.opacity(0.15), radius: 4)
                    .position(x: c.x + r * cos(angle), y: c.y + r * sin(angle))
            }
        }
    }
}

struct SettingsView: View {
    @AppStorage("method") private var method = "dubai"
    @AppStorage("madhab") private var madhab = "shafi"
    @AppStorage("liveActivityEnabled") private var liveOn = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Picker("Calculation method", selection: $method) {
                    ForEach(PrayerEngine.methods) { Text($0.label).tag($0.key) }
                }
                Picker("Asr", selection: $madhab) {
                    Text("Standard (Shafi'i, Maliki, Hanbali)").tag("shafi")
                    Text("Hanafi").tag("hanafi")
                }
                Section {
                    Toggle("Live Activity & Dynamic Island", isOn: $liveOn)
                } footer: {
                    Text("Shows the next prayer countdown on the Lock Screen and Dynamic Island. You can also turn it off in iOS Settings > Noor > Live Activities.")
                }
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.medium])
    }
}
