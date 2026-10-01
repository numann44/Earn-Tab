import ActivityKit
import Foundation

class LiveActivityManager {
    static let shared = LiveActivityManager()
    private init() {}

    func start(startTimeMillis: Int64, hourlyRate: Double) {
        if #available(iOS 16.1, *) {
            // End any existing activities first
            stop()

            let startDate = Date(timeIntervalSince1970: TimeInterval(startTimeMillis) / 1000.0)
            let attributes = EarnTabWidgetAttributes(startTime: startDate)
            let state = EarnTabWidgetAttributes.ContentState(hourlyRate: hourlyRate, currentEarnings: 0.0)

            do {
                _ = try Activity<EarnTabWidgetAttributes>.request(
                    attributes: attributes,
                    contentState: state,
                    pushType: nil
                )
                print("EarnTab: Live Activity started.")
            } catch {
                print("EarnTab: Error starting Live Activity: \(error.localizedDescription)")
            }
        }
    }

    func stop() {
        if #available(iOS 16.1, *) {
            for activity in Activity<EarnTabWidgetAttributes>.activities {
                Task {
                    await activity.end(dismissalPolicy: .immediate)
                }
            }
        }
    }
}
