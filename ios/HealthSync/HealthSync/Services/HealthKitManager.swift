import Foundation
import HealthKit
import CoreLocation

@MainActor
final class HealthKitManager: ObservableObject {
    private let healthStore = HKHealthStore()

    @Published var isAuthorized = false
    @Published var authorizationStatus: String = "Not Determined"

    static let shared = HealthKitManager()
    private init() {}

    // MARK: - Authorization

    var isHealthDataAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    func requestAuthorization() async throws {
        guard isHealthDataAvailable else {
            authorizationStatus = "Health data not available"
            return
        }

        let readTypes = HealthDataTypes.allReadTypes

        try await healthStore.requestAuthorization(toShare: [], read: readTypes)
        isAuthorized = true
        authorizationStatus = "Authorized"
    }

    // MARK: - Quantity Samples

    func fetchQuantitySamples(type: HKQuantityType, since: Date?) async throws -> [QuantitySamplePayload] {
        let identifier = HKQuantityTypeIdentifier(rawValue: type.identifier)
        let unit = HealthDataTypes.preferredUnit(for: identifier)

        let samples: [HKQuantitySample] = try await querySamples(
            sampleType: type,
            predicate: datePredicate(since: since),
            limit: HKObjectQueryNoLimit
        )

        return samples.map { sample in
            QuantitySamplePayload(
                typeIdentifier: sample.quantityType.identifier,
                value: sample.quantity.doubleValue(for: unit),
                unit: unit.unitString,
                startDate: DateFormatters.apiString(from: sample.startDate),
                endDate: DateFormatters.apiString(from: sample.endDate),
                sourceName: sample.sourceRevision.source.name,
                sourceBundleId: sample.sourceRevision.source.bundleIdentifier,
                deviceName: sample.device?.name,
                deviceModel: sample.device?.model,
                metadata: extractMetadata(sample.metadata),
                uuid: sample.uuid.uuidString
            )
        }
    }

    // MARK: - Category Samples

    func fetchCategorySamples(type: HKCategoryType, since: Date?) async throws -> [CategorySamplePayload] {
        let samples: [HKCategorySample] = try await querySamples(
            sampleType: type,
            predicate: datePredicate(since: since),
            limit: HKObjectQueryNoLimit
        )

        return samples.map { sample in
            CategorySamplePayload(
                typeIdentifier: sample.categoryType.identifier,
                value: sample.value,
                startDate: DateFormatters.apiString(from: sample.startDate),
                endDate: DateFormatters.apiString(from: sample.endDate),
                sourceName: sample.sourceRevision.source.name,
                sourceBundleId: sample.sourceRevision.source.bundleIdentifier,
                metadata: extractMetadata(sample.metadata),
                uuid: sample.uuid.uuidString
            )
        }
    }

    // MARK: - Workouts

    func fetchWorkouts(since: Date?) async throws -> [WorkoutPayload] {
        let workouts: [HKWorkout] = try await querySamples(
            sampleType: .workoutType(),
            predicate: datePredicate(since: since),
            limit: HKObjectQueryNoLimit
        )

        var payloads: [WorkoutPayload] = []
        for workout in workouts {
            let events = workout.workoutEvents?.map { event in
                WorkoutEventPayload(
                    eventType: event.type.rawValue,
                    startDate: DateFormatters.apiString(from: event.dateInterval.start),
                    endDate: DateFormatters.apiString(from: event.dateInterval.end)
                )
            }

            let routePoints = try await fetchRoutePoints(for: workout)

            let distanceValue = workout.totalDistance?.doubleValue(for: .meter())
            let energyValue = workout.totalEnergyBurned?.doubleValue(for: .kilocalorie())

            payloads.append(WorkoutPayload(
                workoutActivityType: stringForWorkoutActivityType(workout.workoutActivityType),
                duration: workout.duration,
                totalDistance: distanceValue,
                totalDistanceUnit: distanceValue != nil ? "m" : nil,
                totalEnergyBurned: energyValue,
                totalEnergyBurnedUnit: energyValue != nil ? "kcal" : nil,
                startDate: DateFormatters.apiString(from: workout.startDate),
                endDate: DateFormatters.apiString(from: workout.endDate),
                sourceName: workout.sourceRevision.source.name,
                sourceBundleId: workout.sourceRevision.source.bundleIdentifier,
                metadata: extractMetadata(workout.metadata),
                uuid: workout.uuid.uuidString,
                events: events,
                routePoints: routePoints.isEmpty ? nil : routePoints
            ))
        }
        return payloads
    }

    private func fetchRoutePoints(for workout: HKWorkout) async throws -> [WorkoutRoutePointPayload] {
        let routeType = HKSeriesType.workoutRoute()
        let routes: [HKWorkoutRoute] = try await querySamples(
            sampleType: routeType,
            predicate: HKQuery.predicateForObjects(from: workout),
            limit: HKObjectQueryNoLimit
        )

        var allPoints: [WorkoutRoutePointPayload] = []
        for route in routes {
            let points = try await fetchLocations(for: route)
            allPoints.append(contentsOf: points)
        }
        return allPoints
    }

    private func fetchLocations(for route: HKWorkoutRoute) async throws -> [WorkoutRoutePointPayload] {
        try await withCheckedThrowingContinuation { continuation in
            var collected: [WorkoutRoutePointPayload] = []
            let query = HKWorkoutRouteQuery(route: route) { _, locations, done, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                if let locations = locations {
                    let points = locations.map { loc in
                        WorkoutRoutePointPayload(
                            latitude: loc.coordinate.latitude,
                            longitude: loc.coordinate.longitude,
                            altitude: loc.altitude,
                            timestamp: DateFormatters.apiString(from: loc.timestamp),
                            horizontalAccuracy: loc.horizontalAccuracy,
                            verticalAccuracy: loc.verticalAccuracy,
                            speed: loc.speed >= 0 ? loc.speed : nil,
                            course: loc.course >= 0 ? loc.course : nil
                        )
                    }
                    collected.append(contentsOf: points)
                }
                if done {
                    continuation.resume(returning: collected)
                }
            }
            healthStore.execute(query)
        }
    }

    // MARK: - Correlations

    func fetchCorrelations(since: Date?) async throws -> [CorrelationPayload] {
        let bpType = HKCorrelationType.correlationType(forIdentifier: .bloodPressure)!
        let correlations: [HKCorrelation] = try await querySamples(
            sampleType: bpType,
            predicate: datePredicate(since: since),
            limit: HKObjectQueryNoLimit
        )

        return correlations.map { correlation in
            let objects = correlation.objects.compactMap { obj -> CorrelationObjectPayload? in
                guard let quantitySample = obj as? HKQuantitySample else { return nil }
                let id = HKQuantityTypeIdentifier(rawValue: quantitySample.quantityType.identifier)
                let unit = HealthDataTypes.preferredUnit(for: id)
                return CorrelationObjectPayload(
                    typeIdentifier: quantitySample.quantityType.identifier,
                    value: quantitySample.quantity.doubleValue(for: unit),
                    unit: unit.unitString
                )
            }

            return CorrelationPayload(
                typeIdentifier: correlation.correlationType.identifier,
                startDate: DateFormatters.apiString(from: correlation.startDate),
                endDate: DateFormatters.apiString(from: correlation.endDate),
                sourceName: correlation.sourceRevision.source.name,
                sourceBundleId: correlation.sourceRevision.source.bundleIdentifier,
                metadata: extractMetadata(correlation.metadata),
                uuid: correlation.uuid.uuidString,
                objects: objects
            )
        }
    }

    // MARK: - ECG

    func fetchECGs(since: Date?) async throws -> [ECGPayload] {
        let ecgType = HKObjectType.electrocardiogramType()
        let ecgs: [HKElectrocardiogram] = try await querySamples(
            sampleType: ecgType,
            predicate: datePredicate(since: since),
            limit: HKObjectQueryNoLimit
        )

        var payloads: [ECGPayload] = []
        for ecg in ecgs {
            let voltages = try await fetchVoltageMeasurements(for: ecg)
            let avgHR: Double? = ecg.averageHeartRate.map {
                $0.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
            }

            payloads.append(ECGPayload(
                classification: classificationString(ecg.classification),
                averageHeartRate: avgHR,
                samplingFrequency: ecg.samplingFrequency?.doubleValue(for: .hertz()),
                startDate: DateFormatters.apiString(from: ecg.startDate),
                symptomsStatus: symptomsStatusString(ecg.symptomsStatus),
                sourceName: ecg.sourceRevision.source.name,
                sourceBundleId: ecg.sourceRevision.source.bundleIdentifier,
                uuid: ecg.uuid.uuidString,
                voltageMeasurements: voltages.isEmpty ? nil : voltages
            ))
        }
        return payloads
    }

    private func fetchVoltageMeasurements(for ecg: HKElectrocardiogram) async throws -> [ECGVoltagePayload] {
        try await withCheckedThrowingContinuation { continuation in
            var voltages: [ECGVoltagePayload] = []
            let query = HKElectrocardiogramQuery(ecg) { _, result in
                switch result {
                case .measurement(let measurement):
                    if let voltage = measurement.quantity(for: .appleWatchSimilarToLeadI) {
                        voltages.append(ECGVoltagePayload(
                            voltage: voltage.doubleValue(for: .volt()),
                            timeSinceStart: measurement.timeSinceSampleStart
                        ))
                    }
                case .done:
                    continuation.resume(returning: voltages)
                case .error(let error):
                    continuation.resume(throwing: error)
                @unknown default:
                    break
                }
            }
            healthStore.execute(query)
        }
    }

    // MARK: - Audiograms

    func fetchAudiograms(since: Date?) async throws -> [AudiogramPayload] {
        let audiogramType = HKObjectType.audiogramSampleType()
        let samples: [HKAudiogramSample] = try await querySamples(
            sampleType: audiogramType,
            predicate: datePredicate(since: since),
            limit: HKObjectQueryNoLimit
        )

        return samples.map { sample in
            let points = sample.sensitivityPoints.map { point in
                AudiogramSensitivityPointPayload(
                    frequency: point.frequency.doubleValue(for: .hertz()),
                    leftEarSensitivity: point.leftEarSensitivity?.doubleValue(for: .decibelHearingLevel()),
                    rightEarSensitivity: point.rightEarSensitivity?.doubleValue(for: .decibelHearingLevel())
                )
            }

            return AudiogramPayload(
                startDate: DateFormatters.apiString(from: sample.startDate),
                sourceName: sample.sourceRevision.source.name,
                sourceBundleId: sample.sourceRevision.source.bundleIdentifier,
                metadata: extractMetadata(sample.metadata),
                uuid: sample.uuid.uuidString,
                sensitivityPoints: points
            )
        }
    }

    // MARK: - Clinical Records (requires entitlement)

    func fetchClinicalRecords(since: Date?) async throws -> [ClinicalRecordPayload] {
        // Clinical records require a special entitlement; skip gracefully
        return []
    }

    // MARK: - Generic Query Helper

    private func querySamples<T: HKSample>(
        sampleType: HKSampleType,
        predicate: NSPredicate?,
        limit: Int
    ) async throws -> [T] {
        try await withCheckedThrowingContinuation { continuation in
            let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)
            let query = HKSampleQuery(
                sampleType: sampleType,
                predicate: predicate,
                limit: limit,
                sortDescriptors: [sortDescriptor]
            ) { _, results, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                continuation.resume(returning: (results as? [T]) ?? [])
            }
            healthStore.execute(query)
        }
    }

    // MARK: - Helpers

    private func datePredicate(since: Date?) -> NSPredicate? {
        guard let since = since else { return nil }
        return HKQuery.predicateForSamples(withStart: since, end: nil, options: .strictStartDate)
    }

    private func extractMetadata(_ metadata: [String: Any]?) -> [String: String]? {
        guard let metadata = metadata, !metadata.isEmpty else { return nil }
        var result: [String: String] = [:]
        for (key, value) in metadata {
            result[key] = "\(value)"
        }
        return result
    }

    private func classificationString(_ classification: HKElectrocardiogram.Classification) -> String {
        switch classification {
        case .notSet: return "notSet"
        case .sinusRhythm: return "sinusRhythm"
        case .atrialFibrillation: return "atrialFibrillation"
        case .inconclusiveLowHeartRate: return "inconclusiveLowHeartRate"
        case .inconclusiveHighHeartRate: return "inconclusiveHighHeartRate"
        case .inconclusivePoorReading: return "inconclusivePoorReading"
        case .inconclusiveOther: return "inconclusiveOther"
        case .unrecognized: return "unrecognized"
        @unknown default: return "unknown"
        }
    }

    private func symptomsStatusString(_ status: HKElectrocardiogram.SymptomsStatus) -> String {
        switch status {
        case .notSet: return "notSet"
        case .none: return "none"
        case .present: return "present"
        @unknown default: return "unknown"
        }
    }

    private func stringForWorkoutActivityType(_ type: HKWorkoutActivityType) -> String {
        // Return the HealthKit identifier string
        return "HKWorkoutActivityType(\(type.rawValue))"
    }

    // MARK: - Data Type Counts (for UI)

    func sampleCount(for sampleType: HKSampleType) async throws -> Int {
        try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sampleType,
                predicate: nil,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, results, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                continuation.resume(returning: results?.count ?? 0)
            }
            healthStore.execute(query)
        }
    }
}
