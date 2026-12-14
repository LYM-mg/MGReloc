import Foundation
import UIKit

@MainActor
enum AppIconRotationManager {
    private static let iconCycle: [String?] = [nil, "AppIconTechPulse", "AppIconTechGrid"]
    private static var didAttemptRotationThisLaunch = false

    static func rotateIfNeededForCurrentDate(now: Date = Date(), calendar: Calendar = .current) {
        guard !didAttemptRotationThisLaunch else { return }
        didAttemptRotationThisLaunch = true

        guard UIApplication.shared.supportsAlternateIcons else { return }

        // 按本地时区自然日计算自 1970-01-01 00:00:00 起的“日历天数”，避免 UTC 跨天偏差和夏令时/时区误差
        let startOfDay = calendar.startOfDay(for: now)
        let epochStartOfDay = calendar.startOfDay(for: Date(timeIntervalSince1970: 0))
        let dayIndex = calendar.dateComponents([.day], from: epochStartOfDay, to: startOfDay).day ?? 0
        
        let safeIndex = ((dayIndex % iconCycle.count) + iconCycle.count) % iconCycle.count
        let targetIconName = iconCycle[safeIndex]
        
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
