import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

/// Manages iOS 16.1+ ActivityKit Live Activities & Dynamic Island lifecycle (M10).
final class LiveActivityManager {
  static let shared = LiveActivityManager()
  private init() {}

  func isSupported() -> Bool {
    #if canImport(ActivityKit)
    if #available(iOS 16.1, *) {
      return ActivityAuthorizationInfo().areActivitiesEnabled
    }
    #endif
    return false
  }

  func startOrUpdate(args: [String: Any]) -> Bool {
    #if canImport(ActivityKit)
    if #available(iOS 16.1, *) {
      guard ActivityAuthorizationInfo().areActivitiesEnabled else {
        return false
      }

      let flightId = args["flightId"] as? String ?? ""
      let designator = args["designator"] as? String ?? ""
      let originIata = args["originIata"] as? String ?? ""
      let destinationIata = args["destinationIata"] as? String ?? ""

      let state = FlightActivityAttributes.ContentState(
        pillLabel: args["pillLabel"] as? String ?? "Scheduled",
        severity: args["severity"] as? String ?? "onTime",
        primaryLabel: args["primaryLabel"] as? String ?? "",
        primaryValue: args["primaryValue"] as? String ?? "",
        secondaryLabel: args["secondaryLabel"] as? String ?? "",
        secondaryValue: args["secondaryValue"] as? String ?? "",
        tertiaryLabel: args["tertiaryLabel"] as? String ?? "",
        tertiaryValue: args["tertiaryValue"] as? String ?? "",
        progressFraction: (args["progressFraction"] as? NSNumber)?.doubleValue ?? 0.0,
        isDeadReckoning: args["isDeadReckoning"] as? Bool ?? false
      )

      if let existing = Activity<FlightActivityAttributes>.activities.first(where: {
        $0.attributes.flightId == flightId
      }) {
        Task {
          if #available(iOS 16.2, *) {
            await existing.update(ActivityContent(state: state, staleDate: nil))
          } else {
            await existing.update(using: state)
          }
        }
        return true
      }

      // End any previous flight's activity before pinning the new one.
      for stale in Activity<FlightActivityAttributes>.activities {
        Task {
          if #available(iOS 16.2, *) {
            await stale.end(nil, dismissalPolicy: .immediate)
          } else {
            await stale.end(dismissalPolicy: .immediate)
          }
        }
      }

      let attributes = FlightActivityAttributes(
        flightId: flightId,
        designator: designator,
        originIata: originIata,
        destinationIata: destinationIata
      )
      do {
        if #available(iOS 16.2, *) {
          _ = try Activity<FlightActivityAttributes>.request(
            attributes: attributes,
            content: ActivityContent(state: state, staleDate: nil),
            pushType: nil
          )
        } else {
          _ = try Activity<FlightActivityAttributes>.request(
            attributes: attributes,
            contentState: state,
            pushType: nil
          )
        }
        return true
      } catch {
        return false
      }
    }
    #endif
    return false
  }

  func stopAll() {
    #if canImport(ActivityKit)
    if #available(iOS 16.1, *) {
      for activity in Activity<FlightActivityAttributes>.activities {
        Task {
          if #available(iOS 16.2, *) {
            await activity.end(nil, dismissalPolicy: .immediate)
          } else {
            await activity.end(dismissalPolicy: .immediate)
          }
        }
      }
    }
    #endif
  }
}
