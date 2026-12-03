import SwiftUI
import SandfallKit

/// N1 placeholder: proves the app, the SandfallKit package and the theme colours are wired up.
/// The real title screen arrives in N11.
struct HomeView: View {
    var play: () -> Void = {}
    static var subtitle: String { "\(Game.levelCount.formatted()) pictures in sand, \(Game.worldCount) worlds" }

    var body: some View {
        ZStack {
            Color.paper.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Image(systemName: "hourglass.bottomhalf.filled")
                    .font(.system(size: 56, weight: .regular))
                    .foregroundStyle(Color.accentRed)
                    .accessibilityHidden(true)
                Text("Sandfall")
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .foregroundStyle(Color.ink)
                    .accessibilityIdentifier("title")
                Text(Self.subtitle)
                    .font(.system(.body, design: .default))
                    .foregroundStyle(Color.muted)
                Button(action: play) { Text("Play").font(.title3.weight(.semibold)).frame(minWidth: 160) }
                    .buttonStyle(.glassProminent).tint(Color.accentRed).controlSize(.large)
                    .accessibilityIdentifier("play")
                    .padding(.top, 12)
                Spacer()
                Text("Native build")
                    .font(.footnote.smallCaps())
                    .foregroundStyle(Color.muted)
                    .padding(.bottom, 8)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 32)
        }
    }
}

extension Color {
    /// The web version's base palette (`--bg`, `--fg`, `--muted`, `--accent`).
    static let paper = Color(red: 0xF4 / 255, green: 0xF1 / 255, blue: 0xEA / 255)
    static let ink = Color(red: 0x1D / 255, green: 0x1D / 255, blue: 0x1F / 255)
    static let muted = Color(red: 0x77 / 255, green: 0x73 / 255, blue: 0x6B / 255)
    static let accentRed = Color(red: 0xD6 / 255, green: 0x39 / 255, blue: 0x2B / 255)
}

#Preview { HomeView() }
