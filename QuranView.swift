import SwiftUI

struct SurahInfo: Decodable, Identifiable, Hashable {
    let number: Int
    let name: String
    let englishName: String
    let englishNameTranslation: String
    let numberOfAyahs: Int
    let revelationType: String
    var id: Int { number }
}

struct Ayah: Decodable {
    let number: Int
    let text: String
    let numberInSurah: Int
}

struct SurahEdition: Decodable {
    let ayahs: [Ayah]
}

private struct Resp<T: Decodable>: Decodable { let data: T }

/// Loads from api.alquran.cloud and caches to disk, so the Quran works offline after the first read.
enum QuranAPI {
    static func load<T: Decodable>(_ path: String, as: T.Type, key: String) async throws -> T {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let file = dir.appendingPathComponent("quran-\(key).json")
        if let d = try? Data(contentsOf: file), let v = try? JSONDecoder().decode(Resp<T>.self, from: d) {
            return v.data
        }
        let url = URL(string: "https://api.alquran.cloud/v1/\(path)")!
        let (data, _) = try await URLSession.shared.data(from: url)
        let v = try JSONDecoder().decode(Resp<T>.self, from: data)
        try? data.write(to: file)
        return v.data
    }
}

struct QuranView: View {
    @EnvironmentObject var audio: QuranAudio
    @State private var surahs: [SurahInfo] = []
    @State private var query = ""
    @State private var errorText: String?
    @AppStorage("lastSurah") private var lastSurah = 0

    private var filtered: [SurahInfo] {
        guard !query.isEmpty else { return surahs }
        return surahs.filter {
            $0.englishName.localizedCaseInsensitiveContains(query) ||
            $0.name.contains(query) || String($0.number) == query
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty, lastSurah > 0, let s = surahs.first(where: { $0.number == lastSurah }) {
                    Section("Continue reading") { NavigationLink(value: s) { row(s) } }
                }
                Section {
                    ForEach(filtered) { s in NavigationLink(value: s) { row(s) } }
                }
            }
            .navigationTitle("Quran")
            .searchable(text: $query, prompt: "Search surah")
            .navigationDestination(for: SurahInfo.self) { SurahReader(surah: $0) }
            .contentMargins(.bottom, Theme.barInset + (audio.surah != nil ? 70 : 0), for: .scrollContent)
            .overlay {
                if surahs.isEmpty {
                    if let e = errorText { Text(e).multilineTextAlignment(.center).padding() } else { ProgressView() }
                }
            }
            .task { await load() }
        }
        .frame(maxWidth: 700)
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }

    private func row(_ s: SurahInfo) -> some View {
        HStack(spacing: 14) {
            Text("\(s.number)").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                .frame(width: 36, height: 36).background(Circle().fill(Theme.gold))
            VStack(alignment: .leading, spacing: 2) {
                Text(s.englishName).font(.system(size: 17, weight: .semibold))
                Text("\(s.englishNameTranslation) · \(s.numberOfAyahs) verses")
                    .font(.system(size: 13)).foregroundStyle(.secondary)
            }
            Spacer()
            Text(s.name).font(.system(size: 20, weight: .bold)).foregroundStyle(Theme.gold)
        }
        .padding(.vertical, 4)
    }

    private func load() async {
        do { surahs = try await QuranAPI.load("surah", as: [SurahInfo].self, key: "surahs") }
        catch { errorText = "Connect to the internet once to download the Quran.\nIt will then work offline." }
    }
}

struct SurahReader: View {
    let surah: SurahInfo
    @EnvironmentObject var audio: QuranAudio
    @State private var arabic: [Ayah] = []
    @State private var english: [Ayah] = []
    @State private var failed = false
    @AppStorage("lastSurah") private var lastSurah = 0
    @AppStorage("showTranslation") private var showTranslation = true

    private var isCurrent: Bool { audio.surah?.number == surah.number }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 14) {
                    listenHeader
                    ForEach(Array(arabic.enumerated()), id: \.offset) { i, a in
                        VStack(alignment: .leading, spacing: 10) {
                            Text("\(a.numberInSurah)").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 26, height: 26).background(Circle().fill(Theme.gold))
                            Text(a.text)
                                .font(.system(size: 30, weight: .medium))
                                .lineSpacing(14)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                            if showTranslation, i < english.count {
                                Text(english[i].text).font(.system(size: 16)).foregroundStyle(.secondary)
                            }
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(isCurrent && audio.currentIndex == i ? Theme.gold.opacity(0.14) : Color.clear)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture { Task { await audio.start(surah: surah, from: i) } }
                        .id(i)
                        Divider()
                    }
                }
                .padding(.horizontal, 12).padding(.top, 8)
                .padding(.bottom, Theme.barInset + (audio.surah != nil ? 70 : 0))
            }
            .onChange(of: audio.currentIndex) { _, i in
                if isCurrent { withAnimation { proxy.scrollTo(i, anchor: .center) } }
            }
        }
        .overlay {
            if arabic.isEmpty { if failed { Text("Couldn't load. Check your connection.") } else { ProgressView() } }
        }
        .navigationTitle(surah.englishName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showTranslation.toggle() } label: { Image(systemName: showTranslation ? "text.quote" : "textformat") }
            }
        }
        .task {
            lastSurah = surah.number
            do {
                let eds = try await QuranAPI.load("surah/\(surah.number)/editions/quran-uthmani,en.sahih",
                                                  as: [SurahEdition].self, key: "s\(surah.number)")
                arabic = eds.first?.ayahs ?? []
                english = eds.count > 1 ? eds[1].ayahs : []
            } catch { failed = true }
        }
    }

    private var listenHeader: some View {
        VStack(spacing: 6) {
            HStack {
                Button {
                    if isCurrent { audio.toggle() } else { Task { await audio.start(surah: surah, from: 0) } }
                } label: {
                    Label(isCurrent && audio.isPlaying ? "Pause" : "Listen",
                          systemImage: isCurrent && audio.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(Capsule().fill(Theme.gold))
                        .foregroundStyle(.white)
                }
                Spacer()
                Menu {
                    Picker("Reciter", selection: audio.reciterBinding) {
                        ForEach(QuranAudio.reciters) { Text($0.name).tag($0.id) }
                    }
                } label: {
                    Label(audio.reciterName, systemImage: "person.wave.2")
                        .font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.gold)
                }
            }
            if let e = audio.errorText {
                Text(e).font(.caption).foregroundStyle(.red)
            } else {
                Text("Tap any verse to play from there").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 6)
    }
}
