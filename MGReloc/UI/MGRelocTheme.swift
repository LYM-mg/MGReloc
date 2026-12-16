import SwiftUI
import UIKit

/// Unified visual tokens, surface styles, and haptic helpers for MGReloc.
enum MGRelocTheme {
    static let accent = Color(red: 0.17, green: 0.45, blue: 0.96)
    static let accentDeep = Color(red: 0.11, green: 0.32, blue: 0.84)
    static let emerald = Color(red: 0.09, green: 0.72, blue: 0.48)
    static let amber = Color(red: 0.95, green: 0.60, blue: 0.12)
    static let crimson = Color(red: 0.90, green: 0.25, blue: 0.27)

    static var accentGradient: LinearGradient {
        LinearGradient(colors: [accent, accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var emeraldGradient: LinearGradient {
        LinearGradient(colors: [emerald, Color(red: 0.05, green: 0.56, blue: 0.40)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var crimsonGradient: LinearGradient {
        LinearGradient(colors: [crimson, Color(red: 0.76, green: 0.16, blue: 0.20)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static func hapticLight() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func hapticMedium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func hapticSuccess() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

/// Elevated glass surface for floating map cards and controls.
struct MGRelocGlassCard: ViewModifier {
    var cornerRadius: CGFloat = 24
    var padding: CGFloat = 15

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: [Color.white.opacity(0.32), Color.white.opacity(0.06)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 0.8
                    )
            )
            .shadow(color: .black.opacity(0.16), radius: 18, y: 8)
    }
}

extension View {
    func relocGlassCard(cornerRadius: CGFloat = 24, padding: CGFloat = 15) -> some View {
        modifier(MGRelocGlassCard(cornerRadius: cornerRadius, padding: padding))
    }

    @ViewBuilder
    func relocOnChange<V: Equatable>(of value: V, perform action: @escaping (V) -> Void) -> some View {
        if #available(iOS 17.0, *) {
            onChange(of: value) { _, newValue in action(newValue) }
        } else {
            onChange(of: value, perform: action)
        }
    }
}

/// Compact pill-shaped floating icon button for the map HUD.
struct MapHUDIconButton: View {
    let systemName: String
    var isActive: Bool = false
    var activeColor: Color = MGRelocTheme.accent
    let action: () -> Void

    var body: some View {
        Button {
            MGRelocTheme.hapticLight()
            action()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(isActive ? .white : .primary)
                .frame(width: 42, height: 42)
                .background(isActive ? activeColor : Color(.secondarySystemBackground), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(isActive ? 0.25 : 0.22), lineWidth: 0.7))
                .shadow(color: .black.opacity(0.14), radius: 8, y: 3)
        }
    }
}

/// Primary gradient capsule CTA button used on floating map sheets.
struct MGRelocPrimaryButton: View {
    let title: String
    let systemImage: String
    var gradient: LinearGradient = MGRelocTheme.accentGradient
    var disabled: Bool = false
    var successRippleActive: Bool = false
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var shouldAnimateRipple: Bool {
        successRippleActive && !disabled && !reduceMotion
    }

    var body: some View {
        Button {
            MGRelocTheme.hapticMedium()
            action()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.bold))
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 8)
            .padding(.vertical, 12)
            .background(
                Capsule().fill(
                    disabled
                    ? LinearGradient(colors: [.gray.opacity(0.45), .gray.opacity(0.45)], startPoint: .top, endPoint: .bottom)
                    : gradient
                )
            )
            .shadow(color: disabled ? .clear : .black.opacity(0.15), radius: 6, y: 3)
        }
        .overlay {
            if shouldAnimateRipple {
                ZStack {
                    LiquidGlassSweepSheen()
                    LiquidGlassRippleWave()
                }
                .allowsHitTesting(false)
            }
        }
        .disabled(disabled)
    }
}

/// Repeating liquid-glass highlight sweep.
private struct LiquidGlassSweepSheen: View {
    @State private var sweepProgress: CGFloat = -0.8

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Capsule()
                    .fill(LinearGradient(
                        colors: [Color.white.opacity(0.14), Color.white.opacity(0.015)],
                        startPoint: .top,
                        endPoint: .bottom
                    ))

                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.82), Color.white.opacity(0.28), Color.white.opacity(0.74)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1.2
                    )

                Capsule()
                    .fill(LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: Color.white.opacity(0.08), location: 0.28),
                            .init(color: Color.white.opacity(0.78), location: 0.48),
                            .init(color: Color(red: 0.77, green: 0.94, blue: 1).opacity(0.56), location: 0.54),
                            .init(color: .clear, location: 0.78),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ))
                    .frame(width: max(geometry.size.width * 0.62, 1))
                    .blur(radius: 7)
                    .rotationEffect(.degrees(-8))
                    .offset(x: sweepProgress * geometry.size.width)
                    .mask(Capsule())
            }
            .onAppear {
                withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                    sweepProgress = 0.8
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Red ripple that expands 12.5 points per side and repeats while positioning is active.
private struct LiquidGlassRippleWave: View {
    @State private var expanded = false

    var body: some View {
        GeometryReader { geometry in
            Capsule()
                .stroke(
                    LinearGradient(
                        colors: [
                            Color(red: 1, green: 0.34, blue: 0.36).opacity(0.88),
                            MGRelocTheme.crimson.opacity(0.72),
                            Color(red: 0.76, green: 0.16, blue: 0.20).opacity(0.82)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    lineWidth: 1.5
                )
                .frame(width: geometry.size.width, height: geometry.size.height)
                .scaleEffect(
                    x: expanded ? 1 + 25 / max(geometry.size.width, 1) : 1,
                    y: expanded ? 1 + 25 / max(geometry.size.height, 1) : 1
                )
                .opacity(expanded ? 0 : 0.54)
                .shadow(color: MGRelocTheme.crimson.opacity(expanded ? 0 : 0.38), radius: 9)
                .animation(.easeOut(duration: 1.2).repeatForever(autoreverses: false), value: expanded)
        }
        .allowsHitTesting(false)
        .onAppear {
            DispatchQueue.main.async {
                expanded = true
            }
        }
    }
}

/// Settings-style rounded colored icon badge.
struct SettingsIconBadge: View {
    let systemName: String
    let color: Color

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 28, height: 28)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

/// Subtle animated pulsing dot for live NMEA states.
struct PulsingStatusDot: View {
    let color: Color
    let isPulsing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        ZStack {
            if isPulsing && !reduceMotion {
                Circle()
                    .fill(color.opacity(0.35))
                    .frame(width: 15, height: 15)
                    .scaleEffect(pulse ? 1.35 : 0.75)
                    .opacity(pulse ? 0 : 0.85)
                    .animation(.easeOut(duration: 1.25).repeatForever(autoreverses: false), value: pulse)
            }
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
        }
        .frame(width: 16, height: 16)
        .onAppear {
            if isPulsing && !reduceMotion { pulse = true }
        }
        .relocOnChange(of: isPulsing) { active in
            pulse = active && !reduceMotion
        }
        .relocOnChange(of: reduceMotion) { reduced in
            pulse = isPulsing && !reduced
        }
    }
}
