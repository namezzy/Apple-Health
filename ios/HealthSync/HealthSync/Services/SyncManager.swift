import Foundation
import BackgroundTasks

@MainActor
final class SyncManager: ObservableObject {
    @Published var isSyncing = false
    @Published var progress: Double = 0.0
    @Published var syncStatus: String = "Idle"
    @Published var lastSyncDate: Date?
    @Published var currentOperation: String = ""
    @Published var errorMessage: String?
    @Published var totalRecordsSynced: Int = 0

    private let healthKit = HealthKitManager.shared
    private let api = APIService.shared
    private let batchSize = 500

    private static let lastSyncKey = "lastSyncDate"
    static let backgroundTaskIdentifier = "com.healthsync.refresh"

    static let shared = SyncManager()
    private init() {
        loadLastSyncDate()
    }

    // MARK: - Full Sync

    func performFullSync() async {
        await performSync(since: nil)
    }

    // MARK: - Incremental Sync

    func performIncrementalSync() async {
        await performSync(since: lastSyncDate)
    }

    // MARK: - Core Sync Logic

    private func performSync(since: Date?) async {
        guard !isSyncing else { return }

        isSyncing = true
        progress = 0.0
        errorMessage = nil
        totalRecordsSynced = 0
        syncStatus = "Syncing..."

        let steps: [(String, () async throws -> Int)] = [
            ("Quantity samples",  { try await self.syncQuantitySamples(since: since) }),
            ("Category samples",  { try await self.syncCategorySamples(since: since) }),
            ("Workouts",          { try await self.syncWorkouts(since: since) }),
            ("Correlations",      { try await self.syncCorrelations(since: since) }),
            ("ECGs",              { try await self.syncECGs(since: since) }),
            ("Audiograms",        { try await self.syncAudiograms(since: since) }),
        ]

        let totalSteps = Double(steps.count)

        for (index, (name, operation)) in steps.enumerated() {
            currentOperation = name
            do {
                let count = try await operation()
                totalRecordsSynced += count
            } catch {
                // Log but continue with other types
                print("⚠️ Error syncing \(name): \(error.localizedDescription)")
            }
            progress = Double(index + 1) / totalSteps
        }

        lastSyncDate = Date()
        saveLastSyncDate()
        currentOperation = ""
        syncStatus = "Completed"
        isSyncing = false
    }

    // MARK: - Per-Type Sync

    private func syncQuantitySamples(since: Date?) async throws -> Int {
        var totalCount = 0
        for type in HealthDataTypes.quantityTypes {
            do {
                let samples = try await healthKit.fetchQuantitySamples(type: type, since: since)
                guard !samples.isEmpty else { continue }

                for batch in samples.chunked(into: batchSize) {
                    let request = SyncRequest(quantitySamples: batch)
                    let response = try await api.uploadSyncBatch(request: request)
                    totalCount += response.recordsProcessed ?? batch.count
                }
            } catch {
                // Some types may not be authorized; skip gracefully
                continue
            }
        }
        return totalCount
    }

    private func syncCategorySamples(since: Date?) async throws -> Int {
        var totalCount = 0
        for type in HealthDataTypes.categoryTypes {
            do {
                let samples = try await healthKit.fetchCategorySamples(type: type, since: since)
                guard !samples.isEmpty else { continue }

                for batch in samples.chunked(into: batchSize) {
                    let request = SyncRequest(categorySamples: batch)
                    let response = try await api.uploadSyncBatch(request: request)
                    totalCount += response.recordsProcessed ?? batch.count
                }
            } catch {
                continue
            }
        }
        return totalCount
    }

    private func syncWorkouts(since: Date?) async throws -> Int {
        let workouts = try await healthKit.fetchWorkouts(since: since)
        guard !workouts.isEmpty else { return 0 }

        var totalCount = 0
        for batch in workouts.chunked(into: batchSize) {
            let request = SyncRequest(workouts: batch)
            let response = try await api.uploadSyncBatch(request: request)
            totalCount += response.recordsProcessed ?? batch.count
        }
        return totalCount
    }

    private func syncCorrelations(since: Date?) async throws -> Int {
        let correlations = try await healthKit.fetchCorrelations(since: since)
        guard !correlations.isEmpty else { return 0 }

        var totalCount = 0
        for batch in correlations.chunked(into: batchSize) {
            let request = SyncRequest(correlations: batch)
            let response = try await api.uploadSyncBatch(request: request)
            totalCount += response.recordsProcessed ?? batch.count
        }
        return totalCount
    }

    private func syncECGs(since: Date?) async throws -> Int {
        let ecgs = try await healthKit.fetchECGs(since: since)
        guard !ecgs.isEmpty else { return 0 }

        // ECGs can be large (voltage data), use smaller batch size
        let ecgBatchSize = 50
        var totalCount = 0
        for batch in ecgs.chunked(into: ecgBatchSize) {
            let request = SyncRequest(electrocardiograms: batch)
            let response = try await api.uploadSyncBatch(request: request)
            totalCount += response.recordsProcessed ?? batch.count
        }
        return totalCount
    }

    private func syncAudiograms(since: Date?) async throws -> Int {
        let audiograms = try await healthKit.fetchAudiograms(since: since)
        guard !audiograms.isEmpty else { return 0 }

        let request = SyncRequest(audiograms: audiograms)
        let response = try await api.uploadSyncBatch(request: request)
        return response.recordsProcessed ?? audiograms.count
    }

    // MARK: - Last Sync Persistence

    private func loadLastSyncDate() {
        if let timestamp = UserDefaults.standard.object(forKey: Self.lastSyncKey) as? Double {
            lastSyncDate = Date(timeIntervalSince1970: timestamp)
        }
    }

    private func saveLastSyncDate() {
        guard let date = lastSyncDate else { return }
        UserDefaults.standard.set(date.timeIntervalSince1970, forKey: Self.lastSyncKey)
    }

    func clearLastSync() {
        lastSyncDate = nil
        UserDefaults.standard.removeObject(forKey: Self.lastSyncKey)
        totalRecordsSynced = 0
        syncStatus = "Idle"
    }

    // MARK: - Background Task

    func registerBackgroundTask() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.backgroundTaskIdentifier,
            using: nil
        ) { task in
            self.handleBackgroundTask(task as! BGProcessingTask)
        }
    }

    func scheduleBackgroundSync() {
        let request = BGProcessingTaskRequest(identifier: Self.backgroundTaskIdentifier)
        request.requiresNetworkConnectivity = true
        request.requiresExternalPower = false
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60) // 1 hour

        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("Failed to schedule background sync: \(error)")
        }
    }

    private func handleBackgroundTask(_ task: BGProcessingTask) {
        scheduleBackgroundSync() // re-schedule for next run

        let syncTask = Task {
            await performIncrementalSync()
        }

        task.expirationHandler = {
            syncTask.cancel()
        }

        Task {
            await syncTask.value
            task.setTaskCompleted(success: errorMessage == nil)
        }
    }
}

// MARK: - Array Chunking

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
