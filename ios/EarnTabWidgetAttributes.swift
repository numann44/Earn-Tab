import ActivityKit
import Foundation

@available(iOS 16.1, *)
struct EarnTabWidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var hourlyRate: Double
        var currentEarnings: Double
    }

    var startTime: Date
}
