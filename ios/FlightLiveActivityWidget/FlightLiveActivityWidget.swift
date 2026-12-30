#if canImport(ActivityKit) && canImport(WidgetKit)
import ActivityKit
import SwiftUI
import WidgetKit

/// Flighty-inspired Lock Screen Live Activity & Dynamic Island Widget Extension (M10).
@available(iOS 16.1, *)
struct FlightLiveActivityWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: FlightActivityAttributes.self) { context in
      // Lock Screen / Banner Live Activity
      VStack(alignment: .leading, spacing: 10) {
        HStack {
          Image(systemName: "airplane.departure")
            .foregroundColor(accentColor(for: context.state.severity))
          Text(context.attributes.designator)
            .font(.system(.caption, design: .monospaced).bold())
            .foregroundColor(.secondary)
          Spacer()
          Text(context.state.pillLabel)
            .font(.system(.caption2, design: .monospaced).bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(accentColor(for: context.state.severity).opacity(0.2))
            .foregroundColor(accentColor(for: context.state.severity))
            .clipShape(Capsule())
        }

        HStack(spacing: 10) {
          Text(context.attributes.originIata)
            .font(.system(.title3, design: .monospaced).bold())
          ProgressView(value: min(max(context.state.progressFraction, 0.04), 1.0))
            .tint(accentColor(for: context.state.severity))
          Text(context.attributes.destinationIata)
            .font(.system(.title3, design: .monospaced).bold())
        }

        HStack {
          metricColumn(context.state.primaryLabel, context.state.primaryValue)
          Spacer()
          metricColumn(context.state.secondaryLabel, context.state.secondaryValue)
          Spacer()
          metricColumn(context.state.tertiaryLabel, context.state.tertiaryValue)
        }
      }
      .padding(14)
      .activityBackgroundTint(Color(red: 0.05, green: 0.07, blue: 0.10))
      .activitySystemActionForegroundColor(.white)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Text(context.attributes.originIata)
            .font(.system(.headline, design: .monospaced).bold())
        }
        DynamicIslandExpandedRegion(.trailing) {
          Text(context.attributes.destinationIata)
            .font(.system(.headline, design: .monospaced).bold())
        }
        DynamicIslandExpandedRegion(.center) {
          Text(context.state.pillLabel)
            .font(.system(.caption, design: .monospaced).bold())
            .foregroundColor(accentColor(for: context.state.severity))
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(spacing: 6) {
            ProgressView(value: min(max(context.state.progressFraction, 0.04), 1.0))
              .tint(accentColor(for: context.state.severity))
            HStack {
              Text("\(context.state.primaryLabel): \(context.state.primaryValue)")
              Spacer()
              Text(context.state.secondaryValue)
            }
            .font(.system(.caption2, design: .monospaced))
            .foregroundColor(.secondary)
          }
        }
      } compactLeading: {
        Text("\(context.attributes.originIata)→\(context.attributes.destinationIata)")
          .font(.system(.caption2, design: .monospaced).bold())
      } compactTrailing: {
        Text(context.state.secondaryValue)
          .font(.system(.caption2, design: .monospaced).bold())
          .foregroundColor(accentColor(for: context.state.severity))
      } minimal: {
        Image(systemName: "airplane")
          .foregroundColor(accentColor(for: context.state.severity))
      }
    }
  }

  private func metricColumn(_ label: String, _ value: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(label.uppercased())
        .font(.system(size: 9, weight: .semibold, design: .monospaced))
        .foregroundColor(.secondary)
      Text(value)
        .font(.system(size: 12, weight: .bold, design: .monospaced))
        .foregroundColor(.primary)
    }
  }

  private func accentColor(for severity: String) -> Color {
    switch severity {
    case "critical":
      return Color(red: 1.0, green: 0.33, blue: 0.41)
    case "warning":
      return Color(red: 0.97, green: 0.70, blue: 0.23)
    default:
      return Color(red: 0.10, green: 0.84, blue: 0.53)
    }
  }
}
#endif
