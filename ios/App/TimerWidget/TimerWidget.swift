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
                Text(timerInterval: Date.now...context.state.fireDate, countsDown: true)
                    .monospacedDigit()
                    .font(.title2.bold())
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.metadata?.title ?? "Timer", systemImage: "timer")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: Date.now...context.state.fireDate, countsDown: true)
                        .monospacedDigit()
                }
            } compactLeading: {
                Image(systemName: "timer")
                    .foregroundStyle(.orange)
            } compactTrailing: {
                Text(timerInterval: Date.now...context.state.fireDate, countsDown: true)
                    .monospacedDigit()
                    .frame(width: 48)
            } minimal: {
                Image(systemName: "timer")
                    .foregroundStyle(.orange)
            }
        }
    }
}

public struct TimerMetadata: AlarmMetadata {
    public var title: String
}
