import Foundation
import UIKit
import UserNotifications

@objc(WordArkNativeBridge)
public class WordArkNativeBridge: NSObject {
    @objc public static func isReduceMotionEnabled() -> Bool {
        return UIAccessibility.isReduceMotionEnabled
    }

    @objc public static func getVoiceOverEnabled() -> Bool {
        return UIAccessibility.isVoiceOverRunning
    }

    @objc public static func getPreferredContentSizeScale() -> Float {
        switch UIApplication.shared.preferredContentSizeCategory {
        case .accessibilityExtraExtraExtraLarge, .accessibilityExtraExtraLarge,
             .accessibilityExtraLarge, .accessibilityLarge, .extraExtraExtraLarge:
            return 1.30
        case .extraExtraLarge, .extraLarge:
            return 1.15
        default:
            return 1.00
        }
    }

    @objc public static func impact(_ style: String) {
        let uiStyle: UIImpactFeedbackGenerator.FeedbackStyle
        switch style {
        case "medium": uiStyle = .medium
        case "heavy": uiStyle = .heavy
        default: uiStyle = .light
        }
        DispatchQueue.main.async {
            let gen = UIImpactFeedbackGenerator(style: uiStyle)
            gen.prepare()
            gen.impactOccurred()
        }
    }

    @objc public static func notification(_ kind: String) {
        let nType: UINotificationFeedbackGenerator.FeedbackType
        switch kind {
        case "warning": nType = .warning
        case "error": nType = .error
        default: nType = .success
        }
        DispatchQueue.main.async {
            let gen = UINotificationFeedbackGenerator()
            gen.prepare()
            gen.notificationOccurred(nType)
        }
    }

    @objc public static func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    @objc public static func scheduleNotification(id: String, title: String, body: String, fireUnix: Int64, category: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = category
        let delay = max(1.0, TimeInterval(fireUnix) - Date().timeIntervalSince1970)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        let req = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }

    @objc public static func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
