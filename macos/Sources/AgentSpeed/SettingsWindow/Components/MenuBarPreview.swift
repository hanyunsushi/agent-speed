import AgentSpeedCore
import SwiftUI

/// The right end of a menu bar over a soft wallpaper, showing the status item as the current options draw it.
struct MenuBarPreview: View {
    let model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    private static let barHeight: CGFloat = 24
    private static let height: CGFloat = 58
    private static let cornerRadius: CGFloat = 10
    /// Sample speed as a fraction of the redline: high enough to show the heat color.
    private static let sampleFraction = 0.5

    var body: some View {
        let settings = model.settings
        let dark = colorScheme == .dark
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        ZStack(alignment: .top) {
            PreviewWallpaper(dark: dark)
            HStack(spacing: 14) {
                Spacer(minLength: 0)
                statusItemSample
                Group {
                    Image(systemName: "wifi")
                    Image(systemName: "battery.75percent")
                    Image(systemName: "switch.2")
                    Text(clock)
                }
                .foregroundStyle(.primary.opacity(0.85))
            }
            .font(.system(size: 13))
            .padding(.horizontal, Spacing.s)
            .frame(height: Self.barHeight)
            .frame(maxWidth: .infinity)
            .background { barBackground(dark: dark) }
            .animation(model.accessibility.reduceMotion ? nil : Motion.layout, value: settings.barMode)
            .animation(Motion.fade, value: settings.barShowsUnit)
            .animation(Motion.fade, value: settings.barColoredGlyph)
        }
        .frame(height: Self.height)
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(Color.primary.opacity(contrast == .increased ? 0.32 : 0.1), lineWidth: 1)
        }
        .padding(.vertical, Spacing.xxs)
        .accessibilityHidden(true)
    }

    /// Use the menu bar painter for both live units so the quota preview matches the installed item.
    private var statusItemSample: some View {
        var state = StatusItemState(model: model, time: Clock.now)
        if state.layout.tokenRings {
            let value = model.settings.redline * Self.sampleFraction
            state.value = SpeedFormat.speed(value)
            state.averageValue = SpeedFormat.speed(value / 2)
            state.averageRing = .init(fraction: Self.sampleFraction / 2, fillOpacity: 1, glow: 0)
        }
        state.ring = .init(fraction: Self.sampleFraction, fillOpacity: 1, glow: 0)
        return Image(nsImage: StatusItemArtist.image(for: state))
            .padding(.horizontal, 6)
            .frame(height: 22)
            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }

    private func barBackground(dark: Bool) -> some View {
        let opaque = model.accessibility.reduceTransparency
        let fill: Color = dark
            ? (opaque ? Color(white: 0.16) : Color.black.opacity(0.32))
            : (opaque ? Color(white: 0.95) : Color.white.opacity(0.62))
        return fill
            .overlay(alignment: .bottom) {
                Rectangle().fill(Color.primary.opacity(0.08)).frame(height: 1)
            }
            .mask {
                LinearGradient(
                    stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.42)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
    }

    /// The classic 9:41 on a Tuesday, in the app's language.
    private var clock: String {
        var components = DateComponents()
        components.year = 2026
        components.month = 1
        components.day = 6
        components.hour = 9
        components.minute = 41
        let date = Calendar(identifier: .gregorian).date(from: components) ?? Date()
        return date.formatted(Date.FormatStyle().weekday(.abbreviated).hour().minute().locale(model.l10n.locale))
    }
}

private struct PreviewWallpaper: View {
    let dark: Bool

    var body: some View {
        ZStack {
            dark ? Color(red: 0.075, green: 0.085, blue: 0.125) : Color(red: 0.91, green: 0.93, blue: 0.97)
            RadialGradient(
                colors: [HeatPalette.color(0.12).color.opacity(dark ? 0.38 : 0.32), .clear],
                center: UnitPoint(x: 0.12, y: 1.25),
                startRadius: 0,
                endRadius: 260
            )
            RadialGradient(
                colors: [HeatPalette.color(0.6).color.opacity(dark ? 0.34 : 0.26), .clear],
                center: UnitPoint(x: 0.82, y: 1.4),
                startRadius: 0,
                endRadius: 300
            )
        }
    }
}
