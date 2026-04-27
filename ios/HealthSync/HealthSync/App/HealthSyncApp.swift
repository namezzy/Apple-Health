import SwiftUI

@main
struct HealthSyncApp: App {
    @StateObject private var healthKitManager = HealthKitManager.shared
    @StateObject private var syncManager = SyncManager.shared
    @StateObject private var apiService = APIService.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(healthKitManager)
                .environmentObject(syncManager)
                .environmentObject(apiService)
                .task {
                    do {
                        try await healthKitManager.requestAuthorization()
                    } catch {
                        print("HealthKit authorization failed: \(error)")
                    }
                    syncManager.registerBackgroundTask()
                }
        }
    }
}
