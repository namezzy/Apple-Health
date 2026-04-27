import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var apiService: APIService
    @EnvironmentObject var syncManager: SyncManager
    @EnvironmentObject var healthKitManager: HealthKitManager

    @State private var serverURL: String = ""
    @State private var autoSync = false
    @State private var syncFrequency = 60 // minutes
    @State private var showConnectionResult = false
    @State private var connectionSuccess = false
    @State private var isTesting = false

    private let frequencies = [15, 30, 60, 120, 360, 720, 1440]

    var body: some View {
        NavigationView {
            Form {
                serverSection
                accountSection
                syncSection
                dataSection
                aboutSection
            }
            .navigationTitle("Settings")
            .onAppear {
                serverURL = apiService.serverURL
            }
        }
    }

    // MARK: - Server

    private var serverSection: some View {
        Section(header: Text("Server")) {
            TextField("Server URL", text: $serverURL)
                .keyboardType(.URL)
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .onSubmit {
                    apiService.setServerURL(serverURL)
                }

            Button("Save URL") {
                apiService.setServerURL(serverURL)
            }

            Button {
                Task { await testConnection() }
            } label: {
                HStack {
                    Text("Test Connection")
                    Spacer()
                    if isTesting {
                        ProgressView()
                            .controlSize(.small)
                    } else if showConnectionResult {
                        Image(systemName: connectionSuccess ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundColor(connectionSuccess ? .green : .red)
                    }
                }
            }
            .disabled(isTesting || serverURL.isEmpty)
        }
    }

    // MARK: - Account

    private var accountSection: some View {
        Section(header: Text("Account")) {
            if let username = KeychainHelper.shared.loadString(for: KeychainHelper.usernameKey) {
                HStack {
                    Text("Logged in as")
                    Spacer()
                    Text(username)
                        .foregroundColor(.secondary)
                }
            }

            Button("Logout", role: .destructive) {
                apiService.logout()
            }
        }
    }

    // MARK: - Sync

    private var syncSection: some View {
        Section(header: Text("Sync")) {
            Toggle("Auto Sync", isOn: $autoSync)
                .onChange(of: autoSync) { enabled in
                    if enabled {
                        syncManager.scheduleBackgroundSync()
                    }
                }

            if autoSync {
                Picker("Frequency", selection: $syncFrequency) {
                    ForEach(frequencies, id: \.self) { freq in
                        Text(frequencyLabel(freq)).tag(freq)
                    }
                }
            }

            if let lastSync = syncManager.lastSyncDate {
                HStack {
                    Text("Last Sync")
                    Spacer()
                    Text(DateFormatters.displayDateTime.string(from: lastSync))
                        .foregroundColor(.secondary)
                        .font(.caption)
                }
            }
        }
    }

    // MARK: - Data

    private var dataSection: some View {
        Section(header: Text("Data")) {
            Button("Clear Sync History", role: .destructive) {
                syncManager.clearLastSync()
            }
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        Section(header: Text("About")) {
            HStack {
                Text("Version")
                Spacer()
                Text("1.0.0")
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("HealthKit")
                Spacer()
                Text(healthKitManager.authorizationStatus)
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Data Types")
                Spacer()
                Text("\(HealthDataTypes.quantityTypes.count + HealthDataTypes.categoryTypes.count)")
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Helpers

    private func testConnection() async {
        isTesting = true
        showConnectionResult = false
        do {
            connectionSuccess = try await apiService.testConnection()
        } catch {
            connectionSuccess = false
        }
        isTesting = false
        showConnectionResult = true
    }

    private func frequencyLabel(_ minutes: Int) -> String {
        if minutes < 60 { return "\(minutes) min" }
        if minutes == 60 { return "1 hour" }
        if minutes < 1440 { return "\(minutes / 60) hours" }
        return "Daily"
    }
}
