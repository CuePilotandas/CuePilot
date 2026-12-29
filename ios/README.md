# iOS client

See the [complete installation and user manual](../docs/INSTALLATION_GUIDE.md), especially sections 11 and 12, for generating the Xcode project, building, signing and installing an IPA.

SwiftUI source is in `CuePilot/`; `project.yml` is the XcodeGen specification. The repository does not contain a compiled IPA or signing credentials. The reliable build route is macOS with Xcode and XcodeGen. OpenFruit on Windows is experimental and is not a guaranteed build route.

Signing an IPA is separate from compiling it. A signing utility such as KSIGN can only sign a compatible built IPA when supplied with appropriate signing assets; it does not compile Swift source. The installation method depends on the provisioning profile and distribution type. See Apple's official distribution guides linked in the complete manual.

For local testing, use the Windows agent's LAN address and keep the iPhone and Windows PC on the same trusted network. Plain HTTP is for prototype LAN testing only. Do not expose the development API to the public internet.
