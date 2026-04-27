import SwiftUI
import HealthKit

struct DataBrowserView: View {
    @EnvironmentObject var healthKitManager: HealthKitManager

    private let categories: [(String, [HKSampleType])] = {
        var list: [(String, [HKSampleType])] = [
            ("Body Measurements", [
                .quantityType(forIdentifier: .height),
                .quantityType(forIdentifier: .bodyMass),
                .quantityType(forIdentifier: .bodyMassIndex),
                .quantityType(forIdentifier: .bodyFatPercentage),
                .quantityType(forIdentifier: .leanBodyMass),
                .quantityType(forIdentifier: .waistCircumference),
            ].compactMap { $0 }),
            ("Fitness", [
                .quantityType(forIdentifier: .stepCount),
                .quantityType(forIdentifier: .distanceWalkingRunning),
                .quantityType(forIdentifier: .distanceCycling),
                .quantityType(forIdentifier: .flightsClimbed),
                .quantityType(forIdentifier: .activeEnergyBurned),
                .quantityType(forIdentifier: .appleExerciseTime),
            ].compactMap { $0 }),
            ("Heart", [
                .quantityType(forIdentifier: .heartRate),
                .quantityType(forIdentifier: .restingHeartRate),
                .quantityType(forIdentifier: .walkingHeartRateAverage),
                .quantityType(forIdentifier: .heartRateVariabilitySDNN),
            ].compactMap { $0 }),
            ("Respiratory", [
                .quantityType(forIdentifier: .respiratoryRate),
                .quantityType(forIdentifier: .oxygenSaturation),
                .quantityType(forIdentifier: .vo2Max),
            ].compactMap { $0 }),
            ("Vitals", [
                .quantityType(forIdentifier: .bloodPressureSystolic),
                .quantityType(forIdentifier: .bloodPressureDiastolic),
                .quantityType(forIdentifier: .bodyTemperature),
                .quantityType(forIdentifier: .bloodGlucose),
            ].compactMap { $0 }),
            ("Sleep & Mindfulness", [
                .categoryType(forIdentifier: .sleepAnalysis),
                .categoryType(forIdentifier: .mindfulSession),
            ].compactMap { $0 }),
            ("Mobility", [
                .quantityType(forIdentifier: .walkingSpeed),
                .quantityType(forIdentifier: .walkingStepLength),
                .quantityType(forIdentifier: .stairAscentSpeed),
                .quantityType(forIdentifier: .stairDescentSpeed),
                .quantityType(forIdentifier: .sixMinuteWalkTestDistance),
            ].compactMap { $0 }),
            ("Workouts", [HKSampleType.workoutType()]),
        ]
        return list
    }()

    var body: some View {
        NavigationView {
            List {
                ForEach(categories, id: \.0) { category in
                    Section(header: Text(category.0)) {
                        ForEach(category.1, id: \.identifier) { sampleType in
                            DataTypeRow(sampleType: sampleType)
                        }
                    }
                }
            }
            .navigationTitle("Health Data")
        }
    }
}

struct DataTypeRow: View {
    let sampleType: HKSampleType
    @EnvironmentObject var healthKitManager: HealthKitManager
    @State private var count: Int?

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(displayName(for: sampleType))
                    .font(.body)
                Text(sampleType.identifier)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if let count = count {
                Text("\(count)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            } else {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .task {
            do {
                count = try await healthKitManager.sampleCount(for: sampleType)
            } catch {
                count = 0
            }
        }
    }

    private func displayName(for type: HKSampleType) -> String {
        let id = type.identifier
        // Strip prefix to make a readable name
        let prefixes = [
            "HKQuantityTypeIdentifier",
            "HKCategoryTypeIdentifier",
            "HKCorrelationTypeIdentifier",
        ]
        for prefix in prefixes {
            if id.hasPrefix(prefix) {
                let name = String(id.dropFirst(prefix.count))
                return camelCaseToWords(name)
            }
        }
        if id == "HKWorkoutTypeIdentifier" { return "Workouts" }
        return id
    }

    private func camelCaseToWords(_ str: String) -> String {
        var result = ""
        for char in str {
            if char.isUppercase && !result.isEmpty {
                result += " "
            }
            result += String(char)
        }
        return result
    }
}
