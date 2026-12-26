## Machines
- `mac`: the client, where the user works. The only machine for iOS and macOS builds (Xcode,
  CocoaPods, Fastlane, TestFlight), the iOS Simulator and `agent-device`, the Android
  emulator, release vaults, the user's Helium through `browse`, and macOS-only apps or files.
- `pc`: a host, WSL Ubuntu on the Windows PC (`rex -S pc`, `ssh pc`). Windows itself is
  `pc-win`. It is off until the user powers it on; its checkouts are its own. Host tokens never
  include release vaults.
- Raspberry Pi: a Linux host.
- `router`: the home router (skill `home-network`), reached only with the admin SSH keys.
Pick the machine the task needs and say which one before starting.
