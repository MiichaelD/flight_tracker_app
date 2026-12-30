#if canImport(ActivityKit)
import ActivityKit
import Foundation

/// Shared ActivityKit attributes for Flight Tracker Live Activities & Dynamic Island (M10).
/// Include this file in both the `Runner` app target and the `FlightLiveActivityWidget` extension target.
@available(iOS 16.1, *)
struct FlightActivityAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    var pillLabel: String
    var severity: String
    var primaryLabel: String
    var primaryValue: String
    var secondaryLabel: String
    var secondaryValue: String
    var tertiaryLabel: String
    var tertiaryValue: String
    var progressFraction: Double
    var isDeadReckoning: Bool
  }

  var flightId: String
  var designator: String
  var originIata: String
  var destinationIata: String
}
#endif
