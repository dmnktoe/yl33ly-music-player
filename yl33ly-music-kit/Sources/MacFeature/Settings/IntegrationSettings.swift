#if os(macOS)
import SwiftUI
import Tokens
import yl33lyMusicCore

struct IntegrationSettings: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        Form {
            Section {
                ForEach(ServerCapability.allCases) { capability in
                    LabeledContent {
                        Text(state(of: capability))
                    } label: {
                        Label(capability.title, systemImage: capability.systemImage)
                    }
                }
            } header: {
                Text("Your Server")
            } footer: {
                Text("Detected at every sync. The server decides which features it offers.")
                .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                ForEach(OutsideService.allCases) { service in
                    OutsideServiceToggle(service: service)
                }
            } header: {
                Text("Outside Services")
            } footer: {
                Text("Everything else in yl33ly Music works without these services. Turning one off stops its requests right away.")
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
    }

    private func state(of capability: ServerCapability) -> String {
        guard let capabilities = app.capabilities else { return String(localized: "Unknown") }
        return capabilities.contains(capability) ? String(localized: "Available") : String(localized: "Not Available")
    }
}

private struct OutsideServiceToggle: View {
    let service: OutsideService

    @AppStorage private var isOn: Bool

    init(service: OutsideService) {
        self.service = service
        _isOn = AppStorage(wrappedValue: service.isOnByDefault, service.key, store: AppProfile.defaults)
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            Label {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(verbatim: service.title)
                    Text(verbatim: service.privacyNote)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } icon: {
                Image(systemName: service.systemImage)
            }
        }
        .onChange(of: isOn) { _, isOn in
            if !isOn { service.cancelRequests() }
        }
    }
}
#endif
