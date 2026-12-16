import SwiftUI

enum Theme {
    static let gold = Color(red: 0.475, green: 0.353, blue: 0.141)
    static let sand = Color(red: 0.847, green: 0.808, blue: 0.745)
    static let track = Color(red: 0.933, green: 0.918, blue: 0.890)
    static let slate = Color(red: 0.275, green: 0.318, blue: 0.376)
    static let ink = Color(red: 0.10, green: 0.11, blue: 0.13)
    static let skyTop = Color(red: 0.78, green: 0.88, blue: 0.94)
    static let skyBottom = Color(red: 0.91, green: 0.95, blue: 0.97)
    static let barInset: CGFloat = 100
}

// MARK: - Liquid Glass helper (iOS 26 real glass, material fallback on older iOS)

@available(iOS 26.0, *)
func makeGlass(tint: Color?, interactive: Bool) -> Glass {
    var g = Glass.regular
    if let tint { g = g.tint(tint) }
    if interactive { g = g.interactive() }
    return g
}

struct NoorGlass<S: Shape>: ViewModifier {
    let shape: S
    let tint: Color?
    let interactive: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(makeGlass(tint: tint, interactive: interactive), in: shape)
        } else {
            content
                .background(shape.fill(tint ?? Color.clear))
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.4), lineWidth: 0.6))
        }
    }
}

extension View {
    func noorGlass<S: Shape>(_ shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        modifier(NoorGlass(shape: shape, tint: tint, interactive: interactive))
    }
}

struct SkyBackground: View {
    var body: some View {
        LinearGradient(colors: [Theme.skyTop, Theme.skyBottom, .white], startPoint: .top, endPoint: .bottom)
    }
}
