import SwiftUI
import AVFoundation
import MediaPlayer

struct AudioAyah: Decodable {
    let numberInSurah: Int
    let audio: String?
}
struct AudioEdition: Decodable {
    let ayahs: [AudioAyah]
}

/// Plays a surah verse by verse (streamed from the Al Quran Cloud CDN), with lock-screen controls and background audio.
final class QuranAudio: ObservableObject {
    struct Reciter: Identifiable {
        let id: String
        let name: String
    }
    static let reciters = [
        Reciter(id: "ar.alafasy", name: "Mishary Alafasy"),
        Reciter(id: "ar.abdulbasitmurattal", name: "Abdul Basit (Murattal)"),
        Reciter(id: "ar.husary", name: "Mahmoud Al-Husary"),
        Reciter(id: "ar.minshawi", name: "Al-Minshawi"),
        Reciter(id: "ar.abdurrahmaansudais", name: "Abdurrahman As-Sudais")
    ]

    @Published var surah: SurahInfo?
    @Published var currentIndex = 0
    @Published var isPlaying = false
    @Published var loading = false
    @Published var errorText: String?
    @Published var reciter: String

    private var urls: [URL] = []
    private var finishedAll = false
    private let player = AVPlayer()
    private var endObserver: NSObjectProtocol?

    init() {
        reciter = UserDefaults.standard.string(forKey: "reciter") ?? "ar.alafasy"
        setupRemote()
    }

    var reciterName: String { Self.reciters.first { $0.id == reciter }?.name ?? "" }

    var reciterBinding: Binding<String> {
        Binding(get: { self.reciter }, set: { self.changeReciter($0) })
    }

    // MARK: Controls

    @MainActor
    func start(surah s: SurahInfo, from index: Int) async {
        loading = true
        errorText = nil
        surah = s
        do {
            let ed = try await QuranAPI.load("surah/\(s.number)/\(reciter)", as: AudioEdition.self,
                                             key: "a-\(reciter)-\(s.number)")
            let list: [URL] = ed.ayahs.compactMap { a in a.audio.flatMap { URL(string: $0) } }
            guard !list.isEmpty else { throw URLError(.badServerResponse) }
            urls = list
            loading = false
            playItem(min(max(index, 0), list.count - 1))
        } catch {
            loading = false
            isPlaying = false
            errorText = "Couldn't load audio. Check your connection."
            surah = nil
            urls = []
        }
    }

    func toggle() {
        if isPlaying {
            player.pause()
            isPlaying = false
        } else if urls.isEmpty {
            return
        } else if finishedAll || player.currentItem == nil {
            playItem(finishedAll ? 0 : currentIndex)
        } else {
            configureSession()
            player.play()
            isPlaying = true
        }
        updateNowPlaying()
    }

    func next() { if currentIndex + 1 < urls.count { playItem(currentIndex + 1) } }
    func previous() { playItem(max(currentIndex - 1, 0)) }

    func stop() {
        player.pause()
        player.replaceCurrentItem(with: nil)
        if let o = endObserver { NotificationCenter.default.removeObserver(o); endObserver = nil }
        surah = nil
        urls = []
        isPlaying = false
        finishedAll = false
        updateNowPlaying()
    }

    func changeReciter(_ id: String) {
        guard id != reciter else { return }
        reciter = id
        UserDefaults.standard.set(id, forKey: "reciter")
        if let s = surah, isPlaying {
            let idx = currentIndex
            Task { await start(surah: s, from: idx) }
        }
    }

    // MARK: Internals

    private func playItem(_ i: Int) {
        guard i >= 0, i < urls.count else { return }
        configureSession()
        finishedAll = false
        currentIndex = i
        if let o = endObserver { NotificationCenter.default.removeObserver(o) }
        let item = AVPlayerItem(url: urls[i])
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main
        ) { [weak self] _ in self?.finishedItem() }
        player.replaceCurrentItem(with: item)
        player.play()
        isPlaying = true
        updateNowPlaying()
    }

    private func finishedItem() {
        if currentIndex + 1 < urls.count {
            playItem(currentIndex + 1)
        } else {
            isPlaying = false
            finishedAll = true
            updateNowPlaying()
        }
    }

    private func configureSession() {
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .spokenAudio)
        try? s.setActive(true)
    }

    private func setupRemote() {
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { if self?.isPlaying == false { self?.toggle() } }
            return .success
        }
        c.pauseCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { if self?.isPlaying == true { self?.toggle() } }
            return .success
        }
        c.nextTrackCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { self?.next() }
            return .success
        }
        c.previousTrackCommand.addTarget { [weak self] _ in
            DispatchQueue.main.async { self?.previous() }
            return .success
        }
    }

    private func updateNowPlaying() {
        guard let s = surah else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: "\(s.englishName) — verse \(currentIndex + 1)",
            MPMediaItemPropertyArtist: reciterName,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
    }
}

/// Floating glass player shown above the tab bar while a surah is loaded.
struct MiniPlayer: View {
    @EnvironmentObject var audio: QuranAudio

    var body: some View {
        if let s = audio.surah {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(s.englishName).font(.system(size: 15, weight: .bold)).lineLimit(1)
                    Text("Verse \(audio.currentIndex + 1) of \(s.numberOfAyahs) · \(audio.reciterName)")
                        .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 4)
                control("backward.fill") { audio.previous() }
                if audio.loading {
                    ProgressView().frame(width: 34, height: 34)
                } else {
                    control(audio.isPlaying ? "pause.fill" : "play.fill", size: 20) { audio.toggle() }
                }
                control("forward.fill") { audio.next() }
                control("xmark", size: 14) { audio.stop() }
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 18)
            .frame(height: 58)
            .noorGlass(Capsule(), interactive: true)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func control(_ icon: String, size: CGFloat = 16, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: size, weight: .semibold)).frame(width: 34, height: 34)
        }
    }
}
