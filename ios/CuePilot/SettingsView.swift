import SwiftUI

private enum SettingsTheme {
    static let background = Color(hex: 0x101216)
    static let surface = Color(hex: 0x191D23)
    static let orange = Color(hex: 0xFF9900)
    static let blue = Color(hex: 0x0066FF)
    static let muted = Color(hex: 0x9299A3)
    static let separator = Color.white.opacity(0.08)
}

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255, opacity: 1)
    }
}

struct SettingsView: View {
    @EnvironmentObject private var client: CuePilotClient
    @Environment(\.dismiss) private var dismiss
    @FocusState private var urlFocused: Bool
    @FocusState private var pinFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    agentSection
                    pairingSection
                    securitySection
                    Text("CuePilot currently supports trusted local-network connections. Remote access is not enabled in this prototype.")
                        .font(.footnote)
                        .foregroundStyle(SettingsTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 3)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .background(SettingsTheme.background.ignoresSafeArea())
            .scrollIndicators(.hidden)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .tint(SettingsTheme.orange)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var agentSection: some View {
        settingsCard(title: "Windows agent", subtitle: "CONNECTION") {
            VStack(alignment: .leading, spacing: 12) {
                TextField("http://192.168.1.10:8765", text: $client.baseURL)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .focused($urlFocused)
                    .padding(14)
                    .background(SettingsTheme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(SettingsTheme.separator, lineWidth: 1))
                Button {
                    urlFocused = false
                    client.saveURL()
                    Task { await client.refresh() }
                } label: {
                    HStack {
                        Text("Save address")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 15)
                    .frame(height: 46)
                    .background(SettingsTheme.orange, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var pairingSection: some View {
        settingsCard(title: "Pair this iPhone", subtitle: "DEVICE AUTHORIZATION") {
            VStack(alignment: .leading, spacing: 12) {
                SecureField("Enter pairing PIN", text: $client.pin)
                    .keyboardType(.numberPad)
                    .focused($pinFocused)
                    .padding(14)
                    .background(SettingsTheme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(SettingsTheme.separator, lineWidth: 1))
                Button {
                    pinFocused = false
                    Task { await client.pair() }
                } label: {
                    HStack {
                        Image(systemName: "iphone.gen3")
                        Text("Pair with Windows agent")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 15)
                    .frame(height: 46)
                    .background(SettingsTheme.blue, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .buttonStyle(.plain)
                Text(client.isPaired ? "This iPhone has a saved pairing token." : "Pairing securely stores a device token in iOS Keychain.")
                    .font(.caption)
                    .foregroundStyle(SettingsTheme.muted)
            }
        }
    }

    private var securitySection: some View {
        settingsCard(title: "Device security", subtitle: "ACCESS") {
            Button(role: .destructive) {
                Task { await client.forgetThisDevice() }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "iphone.slash")
                    Text("Unpair this iPhone")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SettingsTheme.muted)
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.red.opacity(0.9))
                .padding(.vertical, 7)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!client.isPaired)
            .opacity(client.isPaired ? 1 : 0.45)
        }
    }

    private func settingsCard<Content: View>(
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            VStack(alignment: .leading, spacing: 5) {
                Text(subtitle)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(1.5)
                    .foregroundStyle(SettingsTheme.orange)
                Text(title)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SettingsTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).strokeBorder(SettingsTheme.separator, lineWidth: 1))
    }
}
