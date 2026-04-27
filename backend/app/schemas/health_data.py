import uuid
from datetime import datetime

from pydantic import BaseModel


class QuantitySampleCreate(BaseModel):
    type_identifier: str
    value: float
    unit: str
    start_date: datetime
    end_date: datetime
    source_name: str
    source_bundle_id: str | None = None
    device_name: str | None = None
    device_model: str | None = None
    metadata: dict | None = None
    uuid: str


class CategorySampleCreate(BaseModel):
    type_identifier: str
    value: int
    start_date: datetime
    end_date: datetime
    source_name: str
    source_bundle_id: str | None = None
    device_name: str | None = None
    device_model: str | None = None
    metadata: dict | None = None
    uuid: str


class WorkoutEventCreate(BaseModel):
    event_type: int
    start_date: datetime
    end_date: datetime | None = None
    metadata: dict | None = None


class WorkoutRoutePointCreate(BaseModel):
    latitude: float
    longitude: float
    altitude: float
    timestamp: datetime
    horizontal_accuracy: float
    vertical_accuracy: float
    speed: float | None = None
    course: float | None = None


class WorkoutCreate(BaseModel):
    workout_activity_type: str
    duration: float
    total_distance: float | None = None
    total_distance_unit: str | None = None
    total_energy_burned: float | None = None
    total_energy_burned_unit: str | None = None
    start_date: datetime
    end_date: datetime
    source_name: str
    source_bundle_id: str | None = None
    device_name: str | None = None
    device_model: str | None = None
    metadata: dict | None = None
    uuid: str
    events: list[WorkoutEventCreate] = []
    route_points: list[WorkoutRoutePointCreate] = []


class CorrelationObjectCreate(BaseModel):
    type_identifier: str
    value: float
    unit: str


class CorrelationCreate(BaseModel):
    type_identifier: str
    start_date: datetime
    end_date: datetime
    source_name: str
    source_bundle_id: str | None = None
    metadata: dict | None = None
    uuid: str
    objects: list[CorrelationObjectCreate] = []


class ECGVoltageMeasurementCreate(BaseModel):
    voltage: float
    time_since_start: float


class ECGCreate(BaseModel):
    classification: str
    average_heart_rate: float | None = None
    sampling_frequency: float
    start_date: datetime
    symptoms_status: str | None = None
    source_name: str
    source_bundle_id: str | None = None
    uuid: str
    voltage_measurements: list[ECGVoltageMeasurementCreate] = []


class AudiogramSensitivityPointCreate(BaseModel):
    frequency: float
    left_ear_sensitivity: float | None = None
    right_ear_sensitivity: float | None = None


class AudiogramCreate(BaseModel):
    start_date: datetime
    source_name: str
    source_bundle_id: str | None = None
    metadata: dict | None = None
    uuid: str
    sensitivity_points: list[AudiogramSensitivityPointCreate] = []


class ClinicalRecordCreate(BaseModel):
    type_identifier: str
    fhir_resource_type: str
    fhir_resource: dict
    display_name: str | None = None
    start_date: datetime
    source_name: str
    source_url: str | None = None
    uuid: str


class SyncRequest(BaseModel):
    quantity_samples: list[QuantitySampleCreate] = []
    category_samples: list[CategorySampleCreate] = []
    workouts: list[WorkoutCreate] = []
    correlations: list[CorrelationCreate] = []
    electrocardiograms: list[ECGCreate] = []
    audiograms: list[AudiogramCreate] = []
    clinical_records: list[ClinicalRecordCreate] = []
    sync_anchor: str | None = None


class SyncResponse(BaseModel):
    synced_count: int
    sync_id: uuid.UUID
    new_anchor: str | None = None
    errors: list[str] = []


class SyncLogResponse(BaseModel):
    id: uuid.UUID
    sync_type: str
    started_at: datetime
    completed_at: datetime | None
    records_synced: int
    status: str
    error_message: str | None
    last_anchor: str | None

    model_config = {"from_attributes": True}
