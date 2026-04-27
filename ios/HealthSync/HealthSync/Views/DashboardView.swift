import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var syncManager: SyncManager
    @EnvironmentObject var apiService: APIService
    @EnvironmentObject var healthKitManager: HealthKitManager

    @State private var isConnected: Bool? = nil

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    connectionCard
                    syncStatusCard
                    syncActionsCard
                    statsCard
                }
                .padding()
            }
            .navigationTitle("HealthSync")
            .task { await checkConnection() }
        }
    }

    // MARK: - Connection Card

    private var connectionCard: some View {
        HStack {
            Image(systemName: connectionIcon)
                .foregroundColor(connectionColor)
                .font(.title2)
            VStack(alignment: .leading) {
                Text(connectionTitle)
                    .font(.headline)
                Text(apiService.serverURL.isEmpty ? "No server configured" : apiService.serverURL)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Button("Test") { Task { await checkConnection() } }
                .buttonStyle(.bordered)
                .controlSize(.small)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.systemBackground)))
        .shadow(color: .black.opacity(0.05), radius: 4)
    }

    private var connectionIcon: String {
        switch isConnected {
        case .some(true): return "checkmark.circle.fill"
        case .some(false): return "xmark.circle.fill"
        case .none: return "circle.dashed"
        }
    }

    private var connectionColor: Color {
        switch isConnected {
        case .some(true): return .green
        case .some(false): return .red
        case .none: return .secondary
        }
    }

    private var connectionTitle: String {
        switch isConnected {
        case .some(true): return "Connected"
        case .some(false): return "Disconnected"
        case .none: return "Checking..."
        }
    }

    // MARK: - Sync Status Card

    private var syncStatusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Sync Status")
                    .font(.headline)
                Spacer()
                Text(syncManager.syncStatus)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            if let lastSync = syncManager.lastSyncDate {
                HStack {
                    Image(systemName: "clock")
                        .foregroundColor(.secondary)
                    Text("Last sync: \(DateFormatters.relativeString(from: lastSync))")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("Never synced")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            if syncManager.isSyncing {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: syncManager.progress)
                        .tint(.blue)
                    Text(syncManager.currentOperation)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if let error = syncManager.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.systemBackground)))
        .shadow(color: .black.opacity(0.05), radius: 4)
    }

    // MARK: - Sync Actions

    private var syncActionsCard: some View {
        VStack(spacing: 12) {
            Button {
                Task { await syncManager.performFullSync() }
            } label: {
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text("Full Sync")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(syncManager.isSyncing || !apiService.isAuthenticated)

            Button {
                Task { await syncManager.performIncrementalSync() }
            } label: {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("Incremental Sync")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(syncManager.isSyncing || !apiService.isAuthenticated || syncManager.lastSyncDate == nil)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.systemBackground)))
        .shadow(color: .black.opacity(0.05), radius: 4)
    }

    // MARK: - Stats

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Summary")
                .font(.headline)

            HStack {
                StatItem(title: "Records Synced", value: "\(syncManager.totalRecordsSynced)")
                StatItem(title: "Data Types", value: "\(HealthDataTypes.quantityTypes.count + HealthDataTypes.categoryTypes.count)")
                StatItem(title: "HealthKit", value: healthKitManager.isAuthorized ? "✓" : "✗")
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.systemBackground)))
        .shadow(color: .black.opacity(0.05), radius: 4)
    }

    // MARK: - Helpers

    private func checkConnection() async {
        guard apiService.isAuthenticated else {
            isConnected = false
            return
        }
        do {
            isConnected = try await apiService.testConnection()
        } catch {
            isConnected = false
        }
    }
}

struct StatItem: View {
    let title: String
    let value: String

    var body: some View {
        VStack {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
