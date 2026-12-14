import SwiftUI

enum InAppTechSplashTheme: Int, CaseIterable {
    case core
    case pulse
    case grid

    static func bucket(for date: Date) -> Int {
        Int(date.timeIntervalSince1970 / 86_400) / 2
    }

    static func theme(for date: Date) -> InAppTechSplashTheme {
        let bucketValue = bucket(for: date)
        let allCases = InAppTechSplashTheme.allCases
        return allCases[bucketValue % allCases.count]
    }

    var gradient: LinearGradient {
        switch self {
        case .core:
            return LinearGradient(colors: [Color(red: 0.03, green: 0.06, blue: 0.15), Color(red: 0.06, green: 0.17, blue: 0.33)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .pulse:
            return LinearGradient(colors: [Color(red: 0.07, green: 0.05, blue: 0.21), Color(red: 0.13, green: 0.06, blue: 0.34)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .grid:
            return LinearGradient(colors: [Color(red: 0.02, green: 0.09, blue: 0.12), Color(red: 0.04, green: 0.19, blue: 0.24)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    var neonColor: Color {
        switch self {
        case .core: return Color(red: 0.00, green: 0.89, blue: 1.00)
        case .pulse: return Color(red: 0.61, green: 0.47, blue: 1.00)
        case .grid: return Color(red: 0.35, green: 1.00, blue: 0.84)
        }
    }
}

struct InAppTechSplashView: View {
    let theme: InAppTechSplashTheme
    let onFinished: () -> Void

    @State private var isAnimating = false
    @State private var opacity: Double = 1

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                theme.gradient
                    .ignoresSafeArea()

                if theme == .grid {
                    TechGridLayer(color: theme.neonColor)
                        .opacity(0.28)
                }

                ZStack {
                    Circle()
                        .stroke(theme.neonColor.opacity(0.65), lineWidth: 3)
                        .frame(width: 160, height: 160)
                        .scaleEffect(isAnimating ? 1.2 : 0.82)
                        .opacity(isAnimating ? 0.16 : 0.55)

                    Circle()
                        .stroke(theme.neonColor.opacity(0.34), lineWidth: 2)
                        .frame(width: 230, height: 230)
                        .scaleEffect(isAnimating ? 1.08 : 0.9)
                        .opacity(isAnimating ? 0.22 : 0.45)

                    Image(systemName: "location.north.circle.fill")
                        .font(.system(size: 96, weight: .semibold))
                        .foregroundStyle(theme.neonColor)
                        .shadow(color: theme.neonColor.opacity(0.55), radius: 22)
                    
                    Image("LaunchMark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 170, height: 170)
                        .shadow(color: theme.neonColor.opacity(0.45), radius: 22)

                    VStack(spacing: 8) {
                        Text("MGReloc")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Relocation Engine")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.72))
                    }
                    .padding(.top, 200)
                }
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.0).repeatCount(1, autoreverses: true)) {
                    isAnimating = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.05) {
                    withAnimation(.easeOut(duration: 0.28)) {
                        opacity = 0
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                        onFinished()
                    }
                }
            }
        }
    }
}

private struct TechGridLayer: View {
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                let step: CGFloat = 38
                var path = Path()

                stride(from: 0, through: size.width, by: step).forEach { x in
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                }

                stride(from: 0, through: size.height, by: step).forEach { y in
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                }

                context.stroke(path, with: .color(color), lineWidth: 0.7)

                var diagonal = Path()
                let diagStep: CGFloat = 130
                stride(from: -size.height, through: size.width, by: diagStep).forEach { offset in
                    diagonal.move(to: CGPoint(x: offset, y: size.height))
                    diagonal.addLine(to: CGPoint(x: offset + size.height, y: 0))
                }
                context.stroke(diagonal, with: .color(color.opacity(0.5)), lineWidth: 0.7)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}
