import Foundation
import UIKit

@MainActor
enum AppIconRotationManager {
    private static let iconCycle: [String?] = [nil, "AppIconTechPulse", "AppIconTechGrid"]
    private static var didAttemptRotationThisLaunch = false

    static func rotateIfNeededForCurrentDate() {
        guard !didAttemptRotationThisLaunch else { return }
        didAttemptRotationThisLaunch = true

        guard UIApplication.shared.supportsAlternateIcons else { return }

        let daysSinceUnixEpoch = Int(Date().timeIntervalSince1970 / 86_400)
        let slotIndex = (daysSinceUnixEpoch / 2) % iconCycle.count
        let targetIconName = iconCycle[slotIndex]

        if UIApplication.shared.alternateIconName == targetIconName {
            return
        }

        UIApplication.shared.setAlternateIconName(targetIconName) { error in
            if let error {
                print("[AppIconRotation] Failed to set icon: \(error.localizedDescription)")
            }
        }
    }
}
