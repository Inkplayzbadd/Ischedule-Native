import WidgetKit
import SwiftUI
import AlarmKit

@main
struct TimerWidgetBundle: WidgetBundle {
    var body: some Widget {
        TimerLiveActivity()
    }
}

struct TimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AlarmAttributes<TimerMetadata>.self) { context in
            HStack {
                Image(systemName: "timer")
                    .foregroundStyle(.orange)
                Text(context.attributes.metadata?.title ?? "Timer")
                    .font(.headline)
                Spacer()
                CountdownTimerText(state: context.state)
                    .font(.title2.bold())
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.metadata?.title ?? "Timer", systemImage: "timer")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    CountdownTimerText(state: context.state)
                }
            } compactLeading: {
                Image(systemName: "timer")
                    .foregroundStyle(.orange)
            } compactTrailing: {
                CountdownTimerText(state: context.state)
                    .frame(width: 48)
            } minimal: {
                Image(systemName: "timer")
                    .foregroundStyle(.orange)
            }
        }
    }
}

struct CountdownTimerText: View {
    let state: AlarmPresentationState

    var body: some View {
        switch state.mode {
        case .countdown(let countdown):
            Text(timerInterval: Date.now...countdown.fireDate, countsDown: true)
                .monospacedDigit()
                .lineLimit(1)
        case .paused:
            Text("Paused")
                .monospacedDigit()
        case .alert:
            Text("0:00")
                .monospacedDigit()
        @unknown default:
            Text("--:--")
                .monospacedDigit()
        }
    }
}

public struct TimerMetadata: AlarmMetadata {
    public var title: String
}
