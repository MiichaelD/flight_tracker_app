# iOS Live Activity & Dynamic Island Widget Extension (M10)

The Flutter MethodChannel bridge (`AppDelegate.swift`, `LiveActivityManager.swift`,
and `FlightActivityAttributes.swift`) and `Info.plist` (`NSSupportsLiveActivities = true`)
are already configured in `ios/Runner/`.

When building for a physical iPhone in Xcode on macOS:

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Choose **File → New → Target → Widget Extension** named `FlightLiveActivityWidget`
   (check **Include Live Activity**).
3. Replace the generated widget file with `FlightLiveActivityWidget.swift` and add
   `ios/Runner/FlightActivityAttributes.swift` to the extension's **Target Membership**.
4. Ensure both `Runner` and `FlightLiveActivityWidget` share the same signing Team
   and iOS 16.1+ deployment target.
