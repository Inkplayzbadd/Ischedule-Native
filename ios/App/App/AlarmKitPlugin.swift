import Foundation
import SwiftUI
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

    private var activeAlarmID: Alarm.ID?

    @objc func startTimer(_ call: CAPPluginCall) {
        let seconds = call.getInt("seconds") ?? 60
        let label = call.getString("label") ?? "Timer"

        if #available(iOS 26.0, *) {
            Task {
                do {
                    let status = try await AlarmManager.shared.requestAuthorization()
                    guard status == .authorized else {
                        call.reject("AlarmKit permission denied")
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
                    call.resolve(["id": id.uuidString])
                } catch {
                    call.reject("AlarmKit error: \(error.localizedDescription)")
                }
            }
        } else {
            call.reject("Requires iOS 26 or later")
        }
    }

    @objc func cancelTimer(_ call: CAPPluginCall) {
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
