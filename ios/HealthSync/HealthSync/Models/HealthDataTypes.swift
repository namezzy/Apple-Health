import HealthKit

struct HealthDataTypes {

    // MARK: - Quantity Types

    static var quantityTypes: [HKQuantityType] {
        var types: [HKQuantityType] = []

        let base: [HKQuantityTypeIdentifier] = [
            // Body Measurements
            .height, .bodyMass, .bodyMassIndex, .bodyFatPercentage,
            .leanBodyMass, .waistCircumference,

            // Fitness
            .stepCount, .distanceWalkingRunning, .distanceCycling,
            .distanceSwimming, .distanceWheelchair, .flightsClimbed,
            .nikeFuel, .appleExerciseTime, .appleStandTime,
            .pushCount, .distanceDownhillSnowSports, .swimmingStrokeCount,

            // Heart
            .heartRate, .restingHeartRate, .walkingHeartRateAverage,
            .heartRateVariabilitySDNN,

            // Respiratory
            .respiratoryRate, .oxygenSaturation, .forcedVitalCapacity,
            .forcedExpiratoryVolume1, .peakExpiratoryFlowRate, .vo2Max,

            // Vitals
            .bloodPressureSystolic, .bloodPressureDiastolic,
            .bodyTemperature, .basalBodyTemperature,
            .bloodGlucose, .insulinDelivery,
            .numberOfTimesFallen, .electrodermalActivity,
            .peripheralPerfusionIndex,

            // Activity
            .activeEnergyBurned, .basalEnergyBurned,

            // Nutrition
            .dietaryEnergyConsumed, .dietaryFatTotal, .dietaryFatSaturated,
            .dietaryFatMonounsaturated, .dietaryFatPolyunsaturated,
            .dietaryCholesterol, .dietaryProtein, .dietaryCarbohydrates,
            .dietaryFiber, .dietarySugar, .dietarySodium, .dietaryCalcium,
            .dietaryIron, .dietaryPotassium, .dietaryVitaminA,
            .dietaryVitaminB6, .dietaryVitaminB12, .dietaryVitaminC,
            .dietaryVitaminD, .dietaryVitaminE, .dietaryVitaminK,
            .dietaryZinc, .dietaryMagnesium, .dietaryWater,
            .dietaryCaffeine, .dietaryManganese, .dietaryChromium,
            .dietaryCopper, .dietaryBiotin, .dietaryFolate,
            .dietaryIodine, .dietaryNiacin, .dietaryPantothenicAcid,
            .dietaryPhosphorus, .dietaryRiboflavin, .dietarySelenium,
            .dietaryThiamin, .dietaryMolybdenum, .dietaryChloride,

            // Mobility
            .walkingSpeed, .walkingStepLength,
            .walkingAsymmetryPercentage, .walkingDoubleSupportPercentage,
            .stairAscentSpeed, .stairDescentSpeed,
            .sixMinuteWalkTestDistance,

            // UV & Audio
            .uvExposure, .environmentalAudioExposure,
            .headphoneAudioExposure,

            // Other
            .inhalerUsage,
        ]

        for id in base {
            if let t = HKQuantityType.quantityType(forIdentifier: id) {
                types.append(t)
            }
        }

        // iOS 14.5+
        if #available(iOS 14.5, *) {
            if let t = HKQuantityType.quantityType(forIdentifier: .appleMoveTime) {
                types.append(t)
            }
        }

        // iOS 16+
        if #available(iOS 16, *) {
            let ios16: [HKQuantityTypeIdentifier] = [
                .heartRateRecoveryOneMinute,
                .runningPower, .runningSpeed,
                .runningStrideLength, .runningVerticalOscillation,
                .runningGroundContactTime,
                .appleSleepingWristTemperature,
            ]
            for id in ios16 {
                if let t = HKQuantityType.quantityType(forIdentifier: id) {
                    types.append(t)
                }
            }
        }

        return types
    }

    // MARK: - Category Types

    static var categoryTypes: [HKCategoryType] {
        var types: [HKCategoryType] = []

        let base: [HKCategoryTypeIdentifier] = [
            .sleepAnalysis, .appleStandHour, .mindfulSession,
            .highHeartRateEvent, .lowHeartRateEvent,
            .irregularHeartRhythmEvent,
            .toothbrushingEvent, .handwashingEvent,
            .sexualActivity, .menstrualFlow,
            .intermenstrualBleeding, .ovulationTestResult,
            .cervicalMucusQuality, .contraceptive,
            .pregnancy, .lactation, .appetiteChanges,
        ]

        for id in base {
            if let t = HKCategoryType.categoryType(forIdentifier: id) {
                types.append(t)
            }
        }

        if #available(iOS 14.3, *) {
            if let t = HKCategoryType.categoryType(forIdentifier: .lowCardioFitnessEvent) {
                types.append(t)
            }
        }

        return types
    }

    // MARK: - Other Types

    static let workoutType = HKObjectType.workoutType()

    static var electrocardiogramType: HKObjectType? {
        return HKObjectType.electrocardiogramType()
    }

    static var audiogramType: HKObjectType? {
        return HKObjectType.audiogramSampleType()
    }

    // MARK: - All Read Types

    static var allReadTypes: Set<HKObjectType> {
        var set = Set<HKObjectType>()
        quantityTypes.forEach { set.insert($0) }
        categoryTypes.forEach { set.insert($0) }
        set.insert(workoutType)
        if let ecg = electrocardiogramType { set.insert(ecg) }
        if let audio = audiogramType { set.insert(audio) }
        set.insert(HKSeriesType.workoutRoute())
        return set
    }

    // MARK: - Preferred Units

    static let preferredUnits: [HKQuantityTypeIdentifier: HKUnit] = [
        // Body
        .height: .meterUnit(with: .centi),
        .bodyMass: .gramUnit(with: .kilo),
        .bodyMassIndex: .count(),
        .bodyFatPercentage: .percent(),
        .leanBodyMass: .gramUnit(with: .kilo),
        .waistCircumference: .meterUnit(with: .centi),

        // Fitness
        .stepCount: .count(),
        .distanceWalkingRunning: .meter(),
        .distanceCycling: .meter(),
        .distanceSwimming: .meter(),
        .distanceWheelchair: .meter(),
        .distanceDownhillSnowSports: .meter(),
        .flightsClimbed: .count(),
        .nikeFuel: .count(),
        .appleExerciseTime: .minute(),
        .appleStandTime: .minute(),
        .pushCount: .count(),
        .swimmingStrokeCount: .count(),

        // Heart
        .heartRate: HKUnit.count().unitDivided(by: .minute()),
        .restingHeartRate: HKUnit.count().unitDivided(by: .minute()),
        .walkingHeartRateAverage: HKUnit.count().unitDivided(by: .minute()),
        .heartRateVariabilitySDNN: .secondUnit(with: .milli),

        // Respiratory
        .respiratoryRate: HKUnit.count().unitDivided(by: .minute()),
        .oxygenSaturation: .percent(),
        .forcedVitalCapacity: .liter(),
        .forcedExpiratoryVolume1: .liter(),
        .peakExpiratoryFlowRate: HKUnit.liter().unitDivided(by: .minute()),
        .vo2Max: HKUnit.literUnit(with: .milli).unitDivided(by: HKUnit.gramUnit(with: .kilo).unitMultiplied(by: .minute())),

        // Vitals
        .bloodPressureSystolic: .millimeterOfMercury(),
        .bloodPressureDiastolic: .millimeterOfMercury(),
        .bodyTemperature: .degreeCelsius(),
        .basalBodyTemperature: .degreeCelsius(),
        .bloodGlucose: HKUnit.moleUnit(with: .milli, molarMass: HKUnitMolarMassBloodGlucose).unitDivided(by: .liter()),
        .insulinDelivery: .internationalUnit(),
        .numberOfTimesFallen: .count(),
        .electrodermalActivity: .siemen(),
        .peripheralPerfusionIndex: .percent(),

        // Activity
        .activeEnergyBurned: .kilocalorie(),
        .basalEnergyBurned: .kilocalorie(),

        // Nutrition
        .dietaryEnergyConsumed: .kilocalorie(),
        .dietaryFatTotal: .gram(),
        .dietaryFatSaturated: .gram(),
        .dietaryFatMonounsaturated: .gram(),
        .dietaryFatPolyunsaturated: .gram(),
        .dietaryCholesterol: .gram(),
        .dietaryProtein: .gram(),
        .dietaryCarbohydrates: .gram(),
        .dietaryFiber: .gram(),
        .dietarySugar: .gram(),
        .dietarySodium: .gram(),
        .dietaryCalcium: .gram(),
        .dietaryIron: .gram(),
        .dietaryPotassium: .gram(),
        .dietaryVitaminA: .gram(),
        .dietaryVitaminB6: .gram(),
        .dietaryVitaminB12: .gram(),
        .dietaryVitaminC: .gram(),
        .dietaryVitaminD: .gram(),
        .dietaryVitaminE: .gram(),
        .dietaryVitaminK: .gram(),
        .dietaryZinc: .gram(),
        .dietaryMagnesium: .gram(),
        .dietaryWater: .liter(),
        .dietaryCaffeine: .gram(),
        .dietaryManganese: .gram(),
        .dietaryChromium: .gram(),
        .dietaryCopper: .gram(),
        .dietaryBiotin: .gram(),
        .dietaryFolate: .gram(),
        .dietaryIodine: .gram(),
        .dietaryNiacin: .gram(),
        .dietaryPantothenicAcid: .gram(),
        .dietaryPhosphorus: .gram(),
        .dietaryRiboflavin: .gram(),
        .dietarySelenium: .gram(),
        .dietaryThiamin: .gram(),
        .dietaryMolybdenum: .gram(),
        .dietaryChloride: .gram(),

        // Mobility
        .walkingSpeed: HKUnit.meter().unitDivided(by: .second()),
        .walkingStepLength: .meterUnit(with: .centi),
        .walkingAsymmetryPercentage: .percent(),
        .walkingDoubleSupportPercentage: .percent(),
        .stairAscentSpeed: HKUnit.meter().unitDivided(by: .second()),
        .stairDescentSpeed: HKUnit.meter().unitDivided(by: .second()),
        .sixMinuteWalkTestDistance: .meter(),

        // Audio & UV
        .uvExposure: .count(),
        .environmentalAudioExposure: .decibelAWeightedSoundPressureLevel(),
        .headphoneAudioExposure: .decibelAWeightedSoundPressureLevel(),

        // Other
        .inhalerUsage: .count(),
    ]

    static func preferredUnit(for identifier: HKQuantityTypeIdentifier) -> HKUnit {
        if let unit = preferredUnits[identifier] {
            return unit
        }
        // iOS 14.5+
        if #available(iOS 14.5, *) {
            if identifier == .appleMoveTime { return .minute() }
        }
        // iOS 16+
        if #available(iOS 16, *) {
            let ios16Units: [HKQuantityTypeIdentifier: HKUnit] = [
                .heartRateRecoveryOneMinute: HKUnit.count().unitDivided(by: .minute()),
                .runningPower: .watt(),
                .runningSpeed: HKUnit.meter().unitDivided(by: .second()),
                .runningStrideLength: .meter(),
                .runningVerticalOscillation: .meterUnit(with: .centi),
                .runningGroundContactTime: .secondUnit(with: .milli),
                .appleSleepingWristTemperature: .degreeCelsius(),
            ]
            if let unit = ios16Units[identifier] { return unit }
        }
        return .count()
    }
}
