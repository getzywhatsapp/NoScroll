import SwiftUI
import FamilyControls

@main
struct NoScrollApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    @Published var isAuthorized: Bool
    @Published var selection: FamilyActivitySelection {
        didSet { SharedState.shared.selection = selection; Shield.apply() }
    }
    @Published var isEnabled: Bool {
        didSet { SharedState.shared.isEnabled = isEnabled; Shield.apply() }
    }
    @Published var unlockMinutes: Int {
        didSet { SharedState.shared.unlockMinutes = unlockMinutes }
    }
    @Published var unlocksToday = 0
    @Published var resistedToday = 0

    var selectedCount: Int {
        selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count
    }

    init() {
        let state = SharedState.shared
        _isAuthorized = Published(initialValue: AuthorizationCenter.shared.authorizationStatus == .approved)
        _selection = Published(initialValue: state.selection)
        _isEnabled = Published(initialValue: state.isEnabled)
        _unlockMinutes = Published(initialValue: state.unlockMinutes)
        refresh()
    }

    func authorize() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            print("Screen Time authorization failed: \(error)")
        }
        isAuthorized = AuthorizationCenter.shared.authorizationStatus == .approved
    }

    /// Reload stats, and re-lock if an unlock window has expired (safety net).
    func refresh() {
        let state = SharedState.shared
        unlocksToday = state.unlocksToday
        resistedToday = state.resistedToday
        isAuthorized = AuthorizationCenter.shared.authorizationStatus == .approved
        if let until = state.unlockedUntil {
            if until < Date() { Shield.apply() }
        } else if isAuthorized {
            Shield.apply()
        }
    }
}

struct ContentView: View {
    @StateObject private var model = AppModel()
    @State private var showPicker = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            List {
                if !model.isAuthorized {
                    Section {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Take back your time")
                                .font(.title2.bold())
                            Text("NoScroll puts a short pause in front of the apps you pick, so you open them on purpose, not out of habit.")
                                .foregroundStyle(.secondary)
                            Button {
                                Task { await model.authorize() }
                            } label: {
                                Text("Allow Screen Time access")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding(.vertical, 8)
                    }
                } else {
                    Section("Today") {
                        StatRow(icon: "hand.raised.fill", color: .green,
                                label: "Times you closed it", value: model.resistedToday)
                        StatRow(icon: "lock.open.fill", color: .orange,
                                label: "Unlocks", value: model.unlocksToday)
                    }

                    Section {
                        Button {
                            showPicker = true
                        } label: {
                            HStack {
                                Text("Choose apps to pause")
                                Spacer()
                                Text("\(model.selectedCount) selected")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } header: {
                        Text("Apps")
                    } footer: {
                        Text("Pick Instagram, Snapchat, YouTube, or anything else you scroll too much.")
                    }

                    Section("Settings") {
                        Toggle("Protection on", isOn: $model.isEnabled)
                        Picker("Each unlock gives", selection: $model.unlockMinutes) {
                            ForEach([2, 5, 10, 15, 30], id: \.self) { m in
                                Text("\(m) min").tag(m)
                            }
                        }
                    }
                }
            }
            .navigationTitle("NoScroll")
            .familyActivityPicker(isPresented: $showPicker, selection: $model.selection)
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active { model.refresh() }
        }
    }
}

private struct StatRow: View {
    let icon: String
    let color: Color
    let label: String
    let value: Int

    var body: some View {
        HStack {
            Image(systemName: icon).foregroundStyle(color)
            Text(label)
            Spacer()
            Text("\(value)").font(.title3.monospacedDigit().bold())
        }
    }
}
