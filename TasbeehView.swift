import SwiftUI
import UIKit

final class TasbeehStore: ObservableObject {
    struct Dhikr {
        let arabic: String
        let name: String
    }
    static let all: [Dhikr] = [
        Dhikr(arabic: "سبحان الله", name: "SubhanAllah"),
        Dhikr(arabic: "الحمد لله", name: "Alhamdulillah"),
        Dhikr(arabic: "لا إله إلا الله", name: "La ilaha illallah"),
        Dhikr(arabic: "الله أكبر", name: "Allahu Akbar")
    ]
    let target = 33

    @Published var index = 0
    @Published var counts: [Int]

    init() {
        let saved = UserDefaults.standard.array(forKey: "tasbeehCounts") as? [Int]
        counts = (saved?.count == Self.all.count) ? saved! : Array(repeating: 0, count: Self.all.count)
    }

    var current: Dhikr { Self.all[index] }
    var count: Int { counts[index] }
    var progress: Double { Double(count % target) / Double(target) }

    func tap() {
        counts[index] += 1
        save()
        if count % target == 0 {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }
    func reset() { counts[index] = 0; save() }
    func next() { index = (index + 1) % Self.all.count }
    private func save() { UserDefaults.standard.set(counts, forKey: "tasbeehCounts") }
}

struct TasbeehView: View {
    @EnvironmentObject var store: TasbeehStore

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.white.ignoresSafeArea()
            Dunes().frame(height: 290).ignoresSafeArea(edges: .bottom)

            VStack(spacing: 0) {
                Text("Tasbeeh").font(.system(size: 18, weight: .semibold)).foregroundStyle(Theme.ink).padding(.top, 14)
                Spacer(minLength: 0)
                Spacer(minLength: 0)

                Text(store.current.arabic)
                    .font(.system(size: 42, weight: .heavy))
                    .foregroundStyle(Theme.gold)
                    .id(store.index)
                    .transition(.opacity)

                ring.padding(.top, 34)

                HStack(spacing: 40) {
                    roundButton("arrow.triangle.2.circlepath") { withAnimation { store.next() } }
                    roundButton("arrow.clockwise") { store.reset() }
                }
                .padding(.top, 36)

                HStack(spacing: 7) {
                    ForEach(0..<TasbeehStore.all.count, id: \.self) { i in
                        Circle().fill(i == store.index ? Theme.gold : Theme.sand).frame(width: 7, height: 7)
                    }
                }
                .padding(.top, 20)

                Spacer(minLength: 0)
                Spacer(minLength: 0)
                Spacer(minLength: 0)
            }
        }
    }

    private var ring: some View {
        let size: CGFloat = 220
        let r = size / 2
        let angle = Angle.degrees(360 * store.progress).radians
        return ZStack {
            Circle().stroke(Theme.track, lineWidth: 9)
            Circle().trim(from: 0, to: store.progress)
                .stroke(Theme.gold, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: store.progress)
            Circle().fill(Theme.gold).frame(width: 30, height: 30)
                .offset(x: r * cos(angle), y: r * sin(angle))
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: store.progress)
            Text("\(store.count)")
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.gold)
                .contentTransition(.numericText())
                .animation(.default, value: store.count)
        }
        .frame(width: size, height: size)
        .contentShape(Circle())
        .onTapGesture { store.tap() }
    }

    private func roundButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 22)).foregroundStyle(Theme.ink)
                .frame(width: 56, height: 56)
                .background(Circle().fill(.white).shadow(color: .black.opacity(0.1), radius: 6, y: 2))
        }
    }
}

struct Dunes: View {
    var body: some View {
        ZStack {
            DuneBack().fill(Theme.sand)
            DuneFront().fill(Theme.gold.opacity(0.95))
        }
    }
}

struct DuneBack: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height
        var p = Path()
        p.move(to: CGPoint(x: 0, y: h * 0.02))
        p.addCurve(to: CGPoint(x: w * 0.30, y: h * 0.50),
                   control1: CGPoint(x: w * 0.08, y: h * 0.28), control2: CGPoint(x: w * 0.18, y: h * 0.42))
        p.addCurve(to: CGPoint(x: w * 0.675, y: h * 0.12),
                   control1: CGPoint(x: w * 0.45, y: h * 0.62), control2: CGPoint(x: w * 0.55, y: h * 0.12))
        p.addCurve(to: CGPoint(x: w, y: h * 0.28),
                   control1: CGPoint(x: w * 0.80, y: h * 0.12), control2: CGPoint(x: w * 0.92, y: h * 0.22))
        p.addLine(to: CGPoint(x: w, y: h))
        p.addLine(to: CGPoint(x: 0, y: h))
        p.closeSubpath()
        return p
    }
}

struct DuneFront: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height
        var p = Path()
        p.move(to: CGPoint(x: 0, y: h * 0.60))
        p.addCurve(to: CGPoint(x: w * 0.29, y: h * 0.385),
                   control1: CGPoint(x: w * 0.10, y: h * 0.52), control2: CGPoint(x: w * 0.20, y: h * 0.385))
        p.addCurve(to: CGPoint(x: w * 0.65, y: h * 0.60),
                   control1: CGPoint(x: w * 0.40, y: h * 0.385), control2: CGPoint(x: w * 0.50, y: h * 0.60))
        p.addCurve(to: CGPoint(x: w, y: h * 0.28),
                   control1: CGPoint(x: w * 0.80, y: h * 0.60), control2: CGPoint(x: w * 0.92, y: h * 0.40))
        p.addLine(to: CGPoint(x: w, y: h))
        p.addLine(to: CGPoint(x: 0, y: h))
        p.closeSubpath()
        return p
    }
}
