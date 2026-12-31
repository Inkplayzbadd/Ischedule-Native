import Foundation
import SwiftUI
import UserNotifications
import Capacitor
import AlarmKit

@objc(AlarmKitPlugin)
public class AlarmKitPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "AlarmKitPlugin"
    public let jsName = "AlarmKitPlugin"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "startTimer", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cancelTimer", returnType: CAPPluginReturnPromise)
    ]

    private var activeAlarmID: UUID?
    private let fallbackNotifID = "ischedule-native-timer"

    @objc func startTimer(_ call: CAPPluginCall) {
        let seconds = max(1, call.getInt("seconds") ?? 60)
        let label = call.getString("label") ?? "Timer"

        if #available(iOS 26.0, *) {
            Task {
                do {
                    let status = try await AlarmManager.shared.requestAuthorization()
                    guard status == .authorized else {
                        self.scheduleLocalNotificationFallback(seconds: seconds, label: label, call: call, reason: "AlarmKit unauthorized")
                        return
                    }

                    let id = UUID()
                    let stopButton = AlarmButton(
                        text: "Done",
                        textColor: .white,
                        systemImageName: "checkmark"
                    )
                    let alert = AlarmPresentation.Alert(
                        title: LocalizedStringResource(stringLiteral: label),
                        stopButton: stopButton
                    )
                    let attributes = AlarmAttributes<TimerMetadata>(
                        presentation: AlarmPresentation(alert: alert),
                        metadata: TimerMetadata(title: label),
                        tintColor: .orange
                    )

                    _ = try await AlarmManager.shared.schedule(
                        id: id,
                        configuration: .timer(duration: TimeInterval(seconds), attributes: attributes)
                    )
                    self.activeAlarmID = id
                    call.resolve(["id": id.uuidString, "engine": "AlarmKit"])
                } catch {
                    self.scheduleLocalNotificationFallback(seconds: seconds, label: label, call: call, reason: error.localizedDescription)
                }
            }
        } else {
            scheduleLocalNotificationFallback(seconds: seconds, label: label, call: call, reason: "Pre-iOS 26")
        }
    }

    private func scheduleLocalNotificationFallback(seconds: Int, label: String, call: CAPPluginCall, reason: String) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            guard granted else {
                call.reject("AlarmKit failed (\(reason)) and Notifications denied")
                return
            }
            center.removePendingNotificationRequests(withIdentifiers: [self.fallbackNotifID])

            let content = UNMutableNotificationContent()
            content.title = label
            content.body = "\(label) finished!"
            content.sound = .default
            if #available(iOS 15.0, *) {
                content.interruptionLevel = .timeSensitive
            }

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
            let request = UNNotificationRequest(identifier: self.fallbackNotifID, content: content, trigger: trigger)
            center.add(request) { addError in
                if let addError = addError {
                    call.reject("Notification error: \(addError.localizedDescription)")
                } else {
                    call.resolve(["id": self.fallbackNotifID, "engine": "LocalNotification", "fallbackReason": reason])
                }
            }
        }
    }

    @objc func cancelTimer(_ call: CAPPluginCall) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [fallbackNotifID])
        if #available(iOS 26.0, *), let id = activeAlarmID {
            Task {
                try? await AlarmManager.shared.cancel(id: id)
                self.activeAlarmID = nil
                call.resolve()
            }
        } else {
            call.resolve()
        }
    }
}

public struct TimerMetadata: AlarmMetadata {
    public var title: String
}
class MyViewController: CAPBridgeViewController {
    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(AlarmKitPlugin())
    }
}
