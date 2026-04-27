import Foundation

// MARK: - Auth

struct AuthRequest: Codable {
    let username: String
    let password: String
}

struct AuthResponse: Codable {
    let accessToken: String
    let tokenType: String

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
    }
}

// MARK: - Quantity Sample

struct QuantitySamplePayload: Codable {
    let typeIdentifier: String
    let value: Double
    let unit: String
    let startDate: String
    let endDate: String
    let sourceName: String?
    let sourceBundleId: String?
    let deviceName: String?
    let deviceModel: String?
    let metadata: [String: String]?
    let uuid: String

    enum CodingKeys: String, CodingKey {
        case typeIdentifier = "type_identifier"
        case value, unit
        case startDate = "start_date"
        case endDate = "end_date"
        case sourceName = "source_name"
        case sourceBundleId = "source_bundle_id"
        case deviceName = "device_name"
        case deviceModel = "device_model"
        case metadata, uuid
    }
}

// MARK: - Category Sample

struct CategorySamplePayload: Codable {
    let typeIdentifier: String
    let value: Int
    let startDate: String
    let endDate: String
    let sourceName: String?
    let sourceBundleId: String?
    let metadata: [String: String]?
    let uuid: String

    enum CodingKeys: String, CodingKey {
        case typeIdentifier = "type_identifier"
        case value
        case startDate = "start_date"
        case endDate = "end_date"
        case sourceName = "source_name"
        case sourceBundleId = "source_bundle_id"
        case metadata, uuid
    }
}

// MARK: - Workout

struct WorkoutEventPayload: Codable {
    let eventType: Int
    let startDate: String
    let endDate: String

    enum CodingKeys: String, CodingKey {
        case eventType = "event_type"
        case startDate = "start_date"
        case endDate = "end_date"
    }
}

struct WorkoutRoutePointPayload: Codable {
    let latitude: Double
    let longitude: Double
    let altitude: Double
    let timestamp: String
    let horizontalAccuracy: Double
    let verticalAccuracy: Double
    let speed: Double?
    let course: Double?

    enum CodingKeys: String, CodingKey {
        case latitude, longitude, altitude, timestamp
        case horizontalAccuracy = "horizontal_accuracy"
        case verticalAccuracy = "vertical_accuracy"
        case speed, course
    }
}

struct WorkoutPayload: Codable {
    let workoutActivityType: String
    let duration: Double
    let totalDistance: Double?
    let totalDistanceUnit: String?
    let totalEnergyBurned: Double?
    let totalEnergyBurnedUnit: String?
    let startDate: String
    let endDate: String
    let sourceName: String?
    let sourceBundleId: String?
    let metadata: [String: String]?
    let uuid: String
    let events: [WorkoutEventPayload]?
    let routePoints: [WorkoutRoutePointPayload]?

    enum CodingKeys: String, CodingKey {
        case workoutActivityType = "workout_activity_type"
        case duration
        case totalDistance = "total_distance"
        case totalDistanceUnit = "total_distance_unit"
        case totalEnergyBurned = "total_energy_burned"
        case totalEnergyBurnedUnit = "total_energy_burned_unit"
        case startDate = "start_date"
        case endDate = "end_date"
        case sourceName = "source_name"
        case sourceBundleId = "source_bundle_id"
        case metadata, uuid, events
        case routePoints = "route_points"
    }
}

// MARK: - Correlation

struct CorrelationObjectPayload: Codable {
    let typeIdentifier: String
    let value: Double
    let unit: String

    enum CodingKeys: String, CodingKey {
        case typeIdentifier = "type_identifier"
        case value, unit
    }
}

struct CorrelationPayload: Codable {
    let typeIdentifier: String
    let startDate: String
    let endDate: String
    let sourceName: String?
    let sourceBundleId: String?
    let metadata: [String: String]?
    let uuid: String
    let objects: [CorrelationObjectPayload]

    enum CodingKeys: String, CodingKey {
        case typeIdentifier = "type_identifier"
        case startDate = "start_date"
        case endDate = "end_date"
        case sourceName = "source_name"
        case sourceBundleId = "source_bundle_id"
        case metadata, uuid, objects
    }
}

// MARK: - ECG

struct ECGVoltagePayload: Codable {
    let voltage: Double
    let timeSinceStart: Double

    enum CodingKeys: String, CodingKey {
        case voltage
        case timeSinceStart = "time_since_start"
    }
}

struct ECGPayload: Codable {
    let classification: String
    let averageHeartRate: Double?
    let samplingFrequency: Double?
    let startDate: String
    let symptomsStatus: String?
    let sourceName: String?
    let sourceBundleId: String?
    let uuid: String
    let voltageMeasurements: [ECGVoltagePayload]?

    enum CodingKeys: String, CodingKey {
        case classification
        case averageHeartRate = "average_heart_rate"
        case samplingFrequency = "sampling_frequency"
        case startDate = "start_date"
        case symptomsStatus = "symptoms_status"
        case sourceName = "source_name"
        case sourceBundleId = "source_bundle_id"
        case uuid
        case voltageMeasurements = "voltage_measurements"
    }
}

// MARK: - Audiogram

struct AudiogramSensitivityPointPayload: Codable {
    let frequency: Double
    let leftEarSensitivity: Double?
    let rightEarSensitivity: Double?

    enum CodingKeys: String, CodingKey {
        case frequency
        case leftEarSensitivity = "left_ear_sensitivity"
        case rightEarSensitivity = "right_ear_sensitivity"
    }
}

struct AudiogramPayload: Codable {
    let startDate: String
    let sourceName: String?
    let sourceBundleId: String?
    let metadata: [String: String]?
    let uuid: String
    let sensitivityPoints: [AudiogramSensitivityPointPayload]

    enum CodingKeys: String, CodingKey {
        case startDate = "start_date"
        case sourceName = "source_name"
        case sourceBundleId = "source_bundle_id"
        case metadata, uuid
        case sensitivityPoints = "sensitivity_points"
    }
}

// MARK: - Clinical Record

struct ClinicalRecordPayload: Codable {
    let typeIdentifier: String
    let fhirResourceType: String?
    let fhirResource: [String: String]?
    let displayName: String?
    let startDate: String
    let sourceName: String?
    let sourceUrl: String?
    let uuid: String

    enum CodingKeys: String, CodingKey {
        case typeIdentifier = "type_identifier"
        case fhirResourceType = "fhir_resource_type"
        case fhirResource = "fhir_resource"
        case displayName = "display_name"
        case startDate = "start_date"
        case sourceName = "source_name"
        case sourceUrl = "source_url"
        case uuid
    }
}

// MARK: - Sync Request / Response

struct SyncRequest: Codable {
    var quantitySamples: [QuantitySamplePayload]?
    var categorySamples: [CategorySamplePayload]?
    var workouts: [WorkoutPayload]?
    var correlations: [CorrelationPayload]?
    var electrocardiograms: [ECGPayload]?
    var audiograms: [AudiogramPayload]?
    var clinicalRecords: [ClinicalRecordPayload]?
    var syncAnchor: String?

    enum CodingKeys: String, CodingKey {
        case quantitySamples = "quantity_samples"
        case categorySamples = "category_samples"
        case workouts, correlations, electrocardiograms, audiograms
        case clinicalRecords = "clinical_records"
        case syncAnchor = "sync_anchor"
    }
}

struct SyncResponse: Codable {
    let status: String
    let recordsProcessed: Int?
    let message: String?
    let syncAnchor: String?

    enum CodingKeys: String, CodingKey {
        case status
        case recordsProcessed = "records_processed"
        case message
        case syncAnchor = "sync_anchor"
    }
}

// MARK: - Sync Status / History

struct SyncStatusResponse: Codable {
    let lastSyncDate: String?
    let totalRecords: Int?
    let status: String?

    enum CodingKeys: String, CodingKey {
        case lastSyncDate = "last_sync_date"
        case totalRecords = "total_records"
        case status
    }
}

struct SyncHistoryItem: Codable, Identifiable {
    let id: String?
    let syncDate: String
    let recordsProcessed: Int
    let status: String
    let duration: Double?

    enum CodingKeys: String, CodingKey {
        case id
        case syncDate = "sync_date"
        case recordsProcessed = "records_processed"
        case status, duration
    }
}
