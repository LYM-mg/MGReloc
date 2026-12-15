import AppIntents
import SwiftUI

@main
struct MGRelocApp: App {
    @ObservedObject private var viewModel = MGRelocViewModel.shared

    init() {
        MGRelocAppShortcuts.updateAppShortcutParameters()
        MGRelocViewModel.applyLayoutDirection(isRTL: MGRelocViewModel.shared.appLanguage.isRTL)
    }

    var body: some Scene {
        let isRTL = viewModel.appLanguage.isRTL
        WindowGroup {
            ContentView(viewModel: viewModel)
                .id(isRTL)
                .tint(MGRelocTheme.accent)
                .preferredColorScheme(viewModel.appearanceMode.colorScheme)
                .environment(\.locale, viewModel.appLanguage.locale)
                .environment(\.layoutDirection, isRTL ? .rightToLeft : .leftToRight)
                .onAppear {
                    MGRelocViewModel.applyLayoutDirection(isRTL: isRTL)
                    AppIconRotationManager.rotateIfNeededForCurrentDate()
                }
                .onOpenURL { url in
                    viewModel.handleIncomingURL(url)
                }
        }
    }
}

struct ContentView: View {
    @ObservedObject var viewModel: MGRelocViewModel
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("ui.splash.lastBucket") private var lastShownSplashBucket = -1
    @State private var activeSplashTheme: InAppTechSplashTheme = .theme(for: Date())
    @State private var isSplashVisible = false
    @State private var showFloatingRestoreConfirm = false

    var body: some View {
        TabView(selection: $viewModel.selectedTab) {
            MapPickerView(viewModel: viewModel, switchToConfig: { viewModel.selectedTab = 1 })
                .tabItem {
                    Label(L10n.tr("tab.location"), systemImage: "location.north.circle.fill")
                }
                .tag(0)

            ConfigurationView(viewModel: viewModel)
                .tabItem {
                    Label(L10n.tr("tab.settings"), systemImage: "gearshape.fill")
                }
                .tag(1)

            ProtocolLogsView(viewModel: viewModel)
                .tabItem {
                    Label(L10n.tr("tab.logs"), systemImage: "waveform.path.ecg")
                }
                .tag(2)
        }
        .overlay {
            if isSplashVisible {
                InAppTechSplashView(theme: activeSplashTheme) {
                    isSplashVisible = false
                }
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .overlay {
            if viewModel.snapshot.isRunning && viewModel.isAccessoryLocationConfirmed && !isSplashVisible {
                ActiveLocationFloatingControl {
                    MGRelocTheme.hapticMedium()
                    showFloatingRestoreConfirm = true
                }
                .zIndex(2)
            }
        }
        .confirmationDialog(
            L10n.tr("map.stop_confirm.title"),
            isPresented: $showFloatingRestoreConfirm,
            titleVisibility: .visible
        ) {
            Button(L10n.tr("map.stop_confirm.button"), role: .destructive) {
                MGRelocTheme.hapticMedium()
                viewModel.stopAndRestore()
            }
            Button(L10n.tr("common.cancel"), role: .cancel) {}
        } message: {
            Text(L10n.tr("map.stop_confirm.message"))
        }
        .animation(.easeInOut(duration: 0.2), value: isSplashVisible)
        .onAppear {
            viewModel.processPendingInboxFiles()
            AppIconRotationManager.rotateIfNeededForCurrentDate()
            showSplashIfNeeded()
        }
        .relocOnChange(of: scenePhase) { phase in
            if phase == .active {
                viewModel.processPendingInboxFiles()
                AppIconRotationManager.rotateIfNeededForCurrentDate()
                showSplashIfNeeded()
            }
        }
        .alert(L10n.tr("common.alert.title"), isPresented: Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )) {
            Button(L10n.tr("common.ok"), role: .cancel) {
                viewModel.alertMessage = nil
            }
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }

    private func showSplashIfNeeded(for date: Date = Date()) {
        let bucket = InAppTechSplashTheme.bucket(for: date)
        activeSplashTheme = InAppTechSplashTheme.theme(for: date)

        guard bucket != lastShownSplashBucket, !isSplashVisible else { return }
        lastShownSplashBucket = bucket
        isSplashVisible = true
    }
}

private struct ActiveLocationFloatingControl: View {
    let action: () -> Void

    @GestureState private var dragTranslation: CGSize = .zero
    @State private var savedCenter: CGPoint?
    @State private var dragDidMove = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let defaultCenter = CGPoint(x: size.width - 128, y: size.height * 0.4)
            let center = savedCenter ?? defaultCenter
            let displayCenter = clampedCenter(
                CGPoint(x: center.x + dragTranslation.width, y: center.y + dragTranslation.height),
                in: size
            )

            Button {
                guard !dragDidMove else { return }
                action()
            } label: {
                HStack(spacing: 9) {
                    ZStack {
                        Circle()
                            .fill(MGRelocTheme.emerald.opacity(0.18))
                            .frame(width: 34, height: 34)
                        Image(systemName: "location.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(MGRelocTheme.emerald)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.tr("floating.location.active"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(L10n.tr("floating.location.restore_hint"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Image(systemName: "arrow.uturn.backward")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(MGRelocTheme.crimson)
                        .padding(.leading, 2)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(.regularMaterial, in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(MGRelocTheme.emerald.opacity(0.35), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.18), radius: 14, x: 0, y: 7)
                .fixedSize()
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.tr("floating.location.active"))
            .accessibilityHint(L10n.tr("floating.location.restore_hint"))
            .position(displayCenter)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .updating($dragTranslation) { value, state, transaction in
                        state = value.translation
                        transaction.animation = nil
                    }
                    .onChanged { value in
                        if hypot(value.translation.width, value.translation.height) > 4 {
                            dragDidMove = true
                        }
                    }
                    .onEnded { value in
                        let next = CGPoint(
                            x: center.x + value.translation.width,
                            y: center.y + value.translation.height
                        )
                        savedCenter = clampedCenter(next, in: size)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            dragDidMove = false
                        }
                    }
            )
        }
    }

    private func clampedCenter(_ point: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(
            x: min(max(point.x, 120), max(120, size.width - 120)),
            y: min(max(point.y, 64), max(64, size.height - 64))
        )
    }
}
