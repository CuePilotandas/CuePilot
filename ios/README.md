# iOS client

SwiftUI source is in `CuePilot/`. Open the project using Xcode on macOS. `project.yml` is an XcodeGen specification; generate the Xcode project with `xcodegen generate` after installing XcodeGen. Then open `CuePilot.xcodeproj`, select your signing team and build.

This repository does not contain a compiled IPA or signing credentials. OpenFruit on Windows is experimental; a macOS/Xcode or hosted macOS build is the reliable route. Use the agent URL on your trusted LAN. HTTP is for local prototype testing only; do not expose this build to the internet.
