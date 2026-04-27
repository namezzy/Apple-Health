"""
Comprehensive HealthKit data models for Apple Health sync.

These models are designed to capture the full breadth of HealthKit data types
and are optimized for:
- Idempotent sync (unique constraint on HealthKit UUID prevents duplicates)
- Grafana visualization (indexed by user, type, and time for fast time-series queries)
- Bulk inserts (ON CONFLICT DO NOTHING for efficient batch sync)
"""

import uuid

from sqlalchemy import (
    DateTime,
    Double,
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    func,
)
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class QuantitySample(Base):
    """Stores all numeric health measurements from HealthKit.

    Covers a wide range of HKQuantityType identifiers including:
    - Activity: steps, distance, flights climbed, active/basal energy
    - Heart: heart rate, resting HR, HRV, blood pressure, blood oxygen
    - Body: weight, BMI, body fat %, lean body mass, height, waist circumference
    - Nutrition: dietary energy, protein, fat, carbs, fiber, sugar, vitamins, minerals
    - Respiratory: respiratory rate, forced vital capacity, peak expiratory flow, VO2 max
    - Mobility: walking speed, step length, asymmetry, double support, stair speed
    - Lab results: blood glucose, insulin delivery, peripheral perfusion index
    - Environment: UV exposure, sound levels, headphone audio levels
    - Other: electrodermal activity, inhaler usage, times fallen, stand time

    The type_identifier field stores the full HealthKit identifier string
    (e.g. "HKQuantityTypeIdentifierStepCount") for unambiguous identification.
    """

    __tablename__ = "quantity_samples"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    type_identifier: Mapped[str] = mapped_column(Text, nullable=False)
    value: Mapped[float] = mapped_column(Double, nullable=False)
    unit: Mapped[str] = mapped_column(Text, nullable=False)
    start_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    end_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    source_name: Mapped[str] = mapped_column(Text, nullable=False)
    source_bundle_id: Mapped[str | None] = mapped_column(Text, nullable=True)
    device_name: Mapped[str | None] = mapped_column(Text, nullable=True)
    device_model: Mapped[str | None] = mapped_column(Text, nullable=True)
    metadata: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    uuid: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    created_at: Mapped[DateTime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    __table_args__ = (
        Index("ix_quantity_samples_user_type_date", "user_id", "type_identifier", "start_date"),
        Index("ix_quantity_samples_start_date", "start_date"),
    )


class CategorySample(Base):
    """Stores categorical/enum health data from HealthKit.

    Covers HKCategoryType identifiers including:
    - Sleep: sleep analysis (in bed, asleep core/deep/REM, awake)
    - Reproductive: menstrual flow, ovulation test, cervical mucus, sexual activity,
      intermenstrual bleeding, contraceptive, pregnancy, lactation
    - Mindfulness: mindful session
    - Hygiene: toothbrushing, handwashing
    - Heart notifications: irregular rhythm, high/low heart rate events
    - Fitness: low cardio fitness event, apple stand hour
    - Mood: appetite changes, mood

    The value field stores the integer enum value as defined by HealthKit
    (e.g. HKCategoryValueSleepAnalysis.asleepCore = 3).
    """

    __tablename__ = "category_samples"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    type_identifier: Mapped[str] = mapped_column(Text, nullable=False)
    value: Mapped[int] = mapped_column(Integer, nullable=False)
    start_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    end_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    source_name: Mapped[str] = mapped_column(Text, nullable=False)
    source_bundle_id: Mapped[str | None] = mapped_column(Text, nullable=True)
    device_name: Mapped[str | None] = mapped_column(Text, nullable=True)
    device_model: Mapped[str | None] = mapped_column(Text, nullable=True)
    metadata: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    uuid: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    created_at: Mapped[DateTime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    __table_args__ = (
        Index("ix_category_samples_user_type_date", "user_id", "type_identifier", "start_date"),
        Index("ix_category_samples_start_date", "start_date"),
    )


class Workout(Base):
    """Stores workout sessions from HealthKit (HKWorkout).

    Covers all HKWorkoutActivityType values including running, cycling, swimming,
    walking, hiking, yoga, strength training, HIIT, dance, martial arts, rowing,
    elliptical, stair climbing, and 80+ other activity types.

    Each workout can have associated events (pause/resume, segments, lap markers)
    and GPS route data points for location-tracked activities.
    """

    __tablename__ = "workouts"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    workout_activity_type: Mapped[str] = mapped_column(Text, nullable=False)
    duration: Mapped[float] = mapped_column(Double, nullable=False)
    total_distance: Mapped[float | None] = mapped_column(Double, nullable=True)
    total_distance_unit: Mapped[str | None] = mapped_column(Text, nullable=True)
    total_energy_burned: Mapped[float | None] = mapped_column(Double, nullable=True)
    total_energy_burned_unit: Mapped[str | None] = mapped_column(Text, nullable=True)
    start_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    end_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    source_name: Mapped[str] = mapped_column(Text, nullable=False)
    source_bundle_id: Mapped[str | None] = mapped_column(Text, nullable=True)
    device_name: Mapped[str | None] = mapped_column(Text, nullable=True)
    device_model: Mapped[str | None] = mapped_column(Text, nullable=True)
    metadata: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    uuid: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    created_at: Mapped[DateTime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    events: Mapped[list["WorkoutEvent"]] = relationship(
        back_populates="workout", cascade="all, delete-orphan"
    )
    route_points: Mapped[list["WorkoutRoutePoint"]] = relationship(
        back_populates="workout", cascade="all, delete-orphan"
    )

    __table_args__ = (
        Index("ix_workouts_user_date", "user_id", "start_date"),
        Index("ix_workouts_activity_type", "workout_activity_type"),
    )


class WorkoutEvent(Base):
    """Events occurring within a workout session.

    Captures pause/resume events, segment markers, lap markers, and other
    HKWorkoutEvent types that divide a workout into logical segments.
    """

    __tablename__ = "workout_events"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    workout_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("workouts.id", ondelete="CASCADE"), nullable=False
    )
    event_type: Mapped[int] = mapped_column(Integer, nullable=False)
    start_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    end_date: Mapped[DateTime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    metadata: Mapped[dict | None] = mapped_column(JSONB, nullable=True)

    workout: Mapped["Workout"] = relationship(back_populates="events")

    __table_args__ = (Index("ix_workout_events_workout_id", "workout_id"),)


class WorkoutRoutePoint(Base):
    """GPS data points for location-tracked workouts.

    Stores CLLocation data captured during outdoor workouts such as running,
    cycling, hiking, etc. Includes latitude/longitude, altitude, accuracy
    metrics, speed, and course heading.
    """

    __tablename__ = "workout_route_points"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    workout_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("workouts.id", ondelete="CASCADE"), nullable=False
    )
    latitude: Mapped[float] = mapped_column(Double, nullable=False)
    longitude: Mapped[float] = mapped_column(Double, nullable=False)
    altitude: Mapped[float] = mapped_column(Double, nullable=False)
    timestamp: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    horizontal_accuracy: Mapped[float] = mapped_column(Double, nullable=False)
    vertical_accuracy: Mapped[float] = mapped_column(Double, nullable=False)
    speed: Mapped[float | None] = mapped_column(Double, nullable=True)
    course: Mapped[float | None] = mapped_column(Double, nullable=True)

    workout: Mapped["Workout"] = relationship(back_populates="route_points")

    __table_args__ = (Index("ix_workout_route_points_workout_id", "workout_id"),)


class Correlation(Base):
    """Stores correlated health data from HealthKit (HKCorrelation).

    Correlations group related samples together, such as:
    - Blood pressure (systolic + diastolic readings)
    - Food items (multiple nutrient measurements for a single meal/food)

    Each correlation contains one or more CorrelationObject children
    representing the individual measurements.
    """

    __tablename__ = "correlation_samples"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    type_identifier: Mapped[str] = mapped_column(Text, nullable=False)
    start_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    end_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    source_name: Mapped[str] = mapped_column(Text, nullable=False)
    source_bundle_id: Mapped[str | None] = mapped_column(Text, nullable=True)
    metadata: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    uuid: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    created_at: Mapped[DateTime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    objects: Mapped[list["CorrelationObject"]] = relationship(
        back_populates="correlation", cascade="all, delete-orphan"
    )

    __table_args__ = (
        Index("ix_correlation_samples_user_type_date", "user_id", "type_identifier", "start_date"),
    )


class CorrelationObject(Base):
    """Individual measurements within a correlation.

    For example, a blood pressure correlation would have two objects:
    one for systolic (type=HKQuantityTypeIdentifierBloodPressureSystolic)
    and one for diastolic (type=HKQuantityTypeIdentifierBloodPressureDiastolic).
    """

    __tablename__ = "correlation_objects"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    correlation_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("correlation_samples.id", ondelete="CASCADE"),
        nullable=False,
    )
    type_identifier: Mapped[str] = mapped_column(Text, nullable=False)
    value: Mapped[float] = mapped_column(Double, nullable=False)
    unit: Mapped[str] = mapped_column(Text, nullable=False)

    correlation: Mapped["Correlation"] = relationship(back_populates="objects")

    __table_args__ = (Index("ix_correlation_objects_correlation_id", "correlation_id"),)


class Electrocardiogram(Base):
    """Stores electrocardiogram (ECG) data from Apple Watch.

    Captures the classification result, average heart rate, and sampling
    frequency. Individual voltage measurements are stored in the related
    ECGVoltageMeasurement table for full waveform reconstruction.

    Classifications include: sinusRhythm, atrialFibrillation,
    inconclusiveLowHeartRate, inconclusiveHighHeartRate,
    inconclusivePoorReading, inconclusiveOther, unrecognized.
    """

    __tablename__ = "electrocardiograms"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    classification: Mapped[str] = mapped_column(Text, nullable=False)
    average_heart_rate: Mapped[float | None] = mapped_column(Double, nullable=True)
    sampling_frequency: Mapped[float] = mapped_column(Double, nullable=False)
    start_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    symptoms_status: Mapped[str | None] = mapped_column(Text, nullable=True)
    source_name: Mapped[str] = mapped_column(Text, nullable=False)
    source_bundle_id: Mapped[str | None] = mapped_column(Text, nullable=True)
    uuid: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    created_at: Mapped[DateTime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    voltage_measurements: Mapped[list["ECGVoltageMeasurement"]] = relationship(
        back_populates="electrocardiogram", cascade="all, delete-orphan"
    )

    __table_args__ = (Index("ix_electrocardiograms_user_date", "user_id", "start_date"),)


class ECGVoltageMeasurement(Base):
    """Individual voltage data points within an ECG recording.

    Stores the raw voltage waveform data sampled at the frequency specified
    in the parent Electrocardiogram record (typically 512 Hz on Apple Watch).
    Voltage is in microvolts, time_since_start is in seconds from the
    beginning of the recording.
    """

    __tablename__ = "ecg_voltage_measurements"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    ecg_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("electrocardiograms.id", ondelete="CASCADE"),
        nullable=False,
    )
    voltage: Mapped[float] = mapped_column(Double, nullable=False)
    time_since_start: Mapped[float] = mapped_column(Double, nullable=False)

    electrocardiogram: Mapped["Electrocardiogram"] = relationship(
        back_populates="voltage_measurements"
    )

    __table_args__ = (Index("ix_ecg_voltage_measurements_ecg_id", "ecg_id"),)


class Audiogram(Base):
    """Stores audiogram (hearing test) data from HealthKit.

    Represents a complete hearing test with sensitivity measurements at
    various frequencies for both ears. Individual frequency/sensitivity
    data points are in the related AudiogramSensitivityPoint table.
    """

    __tablename__ = "audiogram_samples"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    start_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    source_name: Mapped[str] = mapped_column(Text, nullable=False)
    source_bundle_id: Mapped[str | None] = mapped_column(Text, nullable=True)
    uuid: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    metadata: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    created_at: Mapped[DateTime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    sensitivity_points: Mapped[list["AudiogramSensitivityPoint"]] = relationship(
        back_populates="audiogram", cascade="all, delete-orphan"
    )

    __table_args__ = (Index("ix_audiogram_samples_user_date", "user_id", "start_date"),)


class AudiogramSensitivityPoint(Base):
    """Individual frequency/sensitivity measurements within an audiogram.

    Each point represents the hearing threshold at a specific frequency
    for one or both ears. Frequency is in Hz, sensitivity is in dBHL
    (decibels Hearing Level).
    """

    __tablename__ = "audiogram_sensitivity_points"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    audiogram_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("audiogram_samples.id", ondelete="CASCADE"),
        nullable=False,
    )
    frequency: Mapped[float] = mapped_column(Double, nullable=False)
    left_ear_sensitivity: Mapped[float | None] = mapped_column(Double, nullable=True)
    right_ear_sensitivity: Mapped[float | None] = mapped_column(Double, nullable=True)

    audiogram: Mapped["Audiogram"] = relationship(back_populates="sensitivity_points")

    __table_args__ = (Index("ix_audiogram_sensitivity_points_audiogram_id", "audiogram_id"),)


class ClinicalRecord(Base):
    """Stores FHIR-based clinical records from HealthKit.

    Apple Health can import clinical records from healthcare providers
    in FHIR (Fast Healthcare Interoperability Resources) format. This
    includes conditions, medications, allergies, immunizations, lab
    results, procedures, and vital signs.

    The fhir_resource field stores the complete FHIR JSON resource,
    while fhir_resource_type identifies the resource type (e.g.
    "MedicationOrder", "Condition", "AllergyIntolerance").
    """

    __tablename__ = "clinical_records"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    type_identifier: Mapped[str] = mapped_column(Text, nullable=False)
    fhir_resource_type: Mapped[str] = mapped_column(Text, nullable=False)
    fhir_resource: Mapped[dict] = mapped_column(JSONB, nullable=False)
    display_name: Mapped[str | None] = mapped_column(Text, nullable=True)
    start_date: Mapped[DateTime] = mapped_column(DateTime(timezone=True), nullable=False)
    source_name: Mapped[str] = mapped_column(Text, nullable=False)
    source_url: Mapped[str | None] = mapped_column(Text, nullable=True)
    uuid: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    created_at: Mapped[DateTime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    __table_args__ = (
        Index("ix_clinical_records_user_type_date", "user_id", "type_identifier", "start_date"),
    )


class SyncLog(Base):
    """Tracks the history of data sync operations.

    Each sync operation creates a log entry to track progress, record
    counts, and any errors. The last_anchor field stores the HealthKit
    anchor value for HKAnchoredObjectQuery-based incremental sync.
    """

    __tablename__ = "sync_log"

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    sync_type: Mapped[str] = mapped_column(Text, nullable=False)
    started_at: Mapped[DateTime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
    completed_at: Mapped[DateTime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    records_synced: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    status: Mapped[str] = mapped_column(Text, default="in_progress", nullable=False)
    error_message: Mapped[str | None] = mapped_column(Text, nullable=True)
    last_anchor: Mapped[str | None] = mapped_column(Text, nullable=True)

    __table_args__ = (Index("ix_sync_log_user_started", "user_id", "started_at"),)
