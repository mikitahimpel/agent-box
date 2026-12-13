## iOS Simulator
- Drive the iOS Simulator with `agent-device` (skills `ios-simulator`, `agent-device`), not
  computer use: it taps through XCTest and leaves the user's cursor alone.
- Use computer use for the simulator only when agent-device cannot do the step, and say why.
- Screenshots: `agent-device screenshot` or `xcrun simctl io booted screenshot <path>`.
- The simulator's window is Device Hub (Xcode 27 has no Simulator.app):
  `open -a /Applications/Xcode.app/Contents/Applications/DeviceHub.app`.
- `agent-device close` quits the app under test. Before the user looks at the simulator,
  relaunch the app (`xcrun simctl launch <udid> <bundle-id>`).
