import SwiftUI

/// Bottom bar: a Liquid Glass capsule with a glass "slider" pill you can drag or tap between tabs.
struct GlassTabBar: View {
    @Binding var selection: NoorTab
    @State private var dragX: CGFloat? = nil
    private let tabs = NoorTab.allCases

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width / CGFloat(tabs.count)
            let selectedIndex = CGFloat(tabs.firstIndex(of: selection) ?? 0)
            let pillX: CGFloat = dragX.map { min(max($0 - w / 2, 0), geo.size.width - w) } ?? selectedIndex * w
            let hover = min(max(Int((pillX + w / 2) / w), 0), tabs.count - 1)

            ZStack(alignment: .leading) {
                // The sliding glass pill
                Color.clear
                    .frame(width: w - 8, height: geo.size.height - 8)
                    .noorGlass(Capsule(), tint: Theme.slate.opacity(0.55), interactive: true)
                    .offset(x: pillX + 4)
                    .animation(.spring(response: 0.35, dampingFraction: 0.78), value: pillX)

                HStack(spacing: 0) {
                    ForEach(Array(tabs.enumerated()), id: \.element) { i, tab in
                        VStack(spacing: 3) {
                            Image(systemName: tab.icon).font(.system(size: 20, weight: .semibold))
                            Text(tab.title).font(.system(size: 11, weight: .bold))
                        }
                        .foregroundStyle(i == hover ? Color.white : Theme.slate)
                        .frame(width: w, height: geo.size.height)
                        .animation(.easeOut(duration: 0.2), value: hover)
                    }
                }
            }
            .contentShape(Capsule())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { dragX = $0.location.x }
                    .onEnded { v in
                        let i = min(max(Int(v.location.x / w), 0), tabs.count - 1)
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
                            selection = tabs[i]
                            dragX = nil
                        }
                    }
            )
        }
        .frame(height: 68)
        .noorGlass(Capsule())
        .sensoryFeedback(.selection, trigger: selection)
    }
}
