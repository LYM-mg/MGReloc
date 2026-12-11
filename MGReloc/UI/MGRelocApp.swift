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
