import ActivityKit
import WidgetKit
import SwiftUI

struct EarnTabWidgetsLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: EarnTabWidgetAttributes.self) { context in
            // KİLİT EKRANI KARTI TASARIMI
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Shift in progress")
                        .font(.headline)
                        .foregroundColor(.white)

                    Text("Hourly rate: $\(String(format: "%.2f", context.state.hourlyRate)) / hr")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    // CANLI SAYACIN AKTIĞI KISIM (NATIVE SwiftUI)
                    Text(timerInterval: context.attributes.startTime...Date.distantFuture, countsDown: false)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                        .monospacedDigit()
                }
            }
            .padding()
            .background(Color.black.opacity(0.9))
            .activityBackgroundTint(Color.black.opacity(0.8))
            .activitySystemActionForegroundColor(Color.white)

        } dynamicIsland: { context in
            // DYNAMIC ISLAND (DYNAMIC ISLAND OLAN MODELLER İÇİN)
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text("EarnTab")
                        .font(.headline)
                        .foregroundColor(.blue)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.attributes.startTime...Date.distantFuture, countsDown: false)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                        .monospacedDigit()
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Hourly rate: $\(String(format: "%.2f", context.state.hourlyRate)) / hr")
                        .foregroundColor(.gray)
                }
            } compactLeading: {
                Text("⏳")
            } compactTrailing: {
                Text(timerInterval: context.attributes.startTime...Date.distantFuture, countsDown: false)
                    .foregroundColor(.blue)
                    .monospacedDigit()
            } minimal: {
                Text("⏳")
            }
        }
    }
}
