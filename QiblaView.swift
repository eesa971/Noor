import SwiftUI
import Adhan

struct QiblaView: View {
    @EnvironmentObject var loc: LocationService

    private var bearing: Double {
        Qibla(coordinates: Coordinates(latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude)).direction
    }

    var body: some View {
        let delta = ((bearing - loc.heading + 540).truncatingRemainder(dividingBy: 360)) - 180
        let rotation = bearing - loc.heading
        let aligned = abs(delta) < 4

        ZStack {
            SkyBackground().ignoresSafeArea()
            VStack(spacing: 28) {
                Text("Qibla").font(.system(size: 18, weight: .semibold)).foregroundStyle(Theme.ink)
                Spacer()
                ZStack {
                    Circle().stroke(Theme.track, lineWidth: 12)
                    // compass letters rotate with the phone
                    ForEach(Array(["N", "E", "S", "W"].enumerated()), id: \.offset) { i, l in
                        Text(l).font(.system(size: 15, weight: .bold)).foregroundStyle(i == 0 ? Theme.gold : Theme.slate)
                            .offset(y: -140)
                            .rotationEffect(.degrees(Double(i) * 90))
                    }
                    .rotationEffect(.degrees(-loc.heading))

                    VStack(spacing: 0) {
                        Image(systemName: "cube.fill").font(.system(size: 26))
                            .foregroundStyle(aligned ? Color.green : Theme.gold)
                        Capsule().fill(aligned ? Color.green : Theme.gold).frame(width: 8, height: 90)
                        Spacer()
                    }
                    .frame(height: 220)
                    .rotationEffect(.degrees(rotation))
                }
                .frame(width: 290, height: 290)
                .padding(30)
                .noorGlass(Circle())
                .animation(.easeOut(duration: 0.2), value: rotation)

                Text(aligned ? "You're facing the Qibla" : "Turn until the Kaaba points up")
                    .font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.ink)
                Text("Qibla is \(Int(bearing))° from North").font(.system(size: 14)).foregroundStyle(.secondary)
                Spacer()
                Spacer().frame(height: Theme.barInset - 30)
            }
        }
        .sensoryFeedback(.impact, trigger: aligned)
        .onAppear { loc.startHeading() }
        .onDisappear { loc.stopHeading() }
    }
}
