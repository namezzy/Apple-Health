import logging
import uuid
from datetime import datetime, timezone

from sqlalchemy import delete, func, text
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.health_data import (
    Audiogram,
    AudiogramSensitivityPoint,
    CategorySample,
    ClinicalRecord,
    Correlation,
    CorrelationObject,
    ECGVoltageMeasurement,
    Electrocardiogram,
    QuantitySample,
    SyncLog,
    Workout,
    WorkoutEvent,
    WorkoutRoutePoint,
)
from app.schemas.health_data import SyncRequest, SyncResponse

logger = logging.getLogger(__name__)


class SyncService:
    @staticmethod
    async def process_sync(
        db: AsyncSession, user_id: uuid.UUID, sync_request: SyncRequest
    ) -> SyncResponse:
        sync_log = SyncLog(
            user_id=user_id,
            sync_type="incremental" if sync_request.sync_anchor else "full",
            status="in_progress",
            last_anchor=sync_request.sync_anchor,
        )
        db.add(sync_log)
        await db.flush()

        total_synced = 0
        errors: list[str] = []

        try:
            if sync_request.quantity_samples:
                count = await SyncService._sync_quantity_samples(
                    db, user_id, sync_request.quantity_samples
                )
                total_synced += count

            if sync_request.category_samples:
                count = await SyncService._sync_category_samples(
                    db, user_id, sync_request.category_samples
                )
                total_synced += count

            if sync_request.workouts:
                count = await SyncService._sync_workouts(db, user_id, sync_request.workouts)
                total_synced += count

            if sync_request.correlations:
                count = await SyncService._sync_correlations(
                    db, user_id, sync_request.correlations
                )
                total_synced += count

            if sync_request.electrocardiograms:
                count = await SyncService._sync_electrocardiograms(
                    db, user_id, sync_request.electrocardiograms
                )
                total_synced += count

            if sync_request.audiograms:
                count = await SyncService._sync_audiograms(db, user_id, sync_request.audiograms)
                total_synced += count

            if sync_request.clinical_records:
                count = await SyncService._sync_clinical_records(
                    db, user_id, sync_request.clinical_records
                )
                total_synced += count

            sync_log.status = "completed"
            sync_log.completed_at = datetime.now(timezone.utc)
            sync_log.records_synced = total_synced

            new_anchor = datetime.now(timezone.utc).isoformat()

            return SyncResponse(
                synced_count=total_synced,
                sync_id=sync_log.id,
                new_anchor=new_anchor,
                errors=errors,
            )

        except Exception as e:
            logger.exception("Sync failed")
            sync_log.status = "failed"
            sync_log.error_message = str(e)
            sync_log.completed_at = datetime.now(timezone.utc)
            raise

    @staticmethod
    async def _sync_quantity_samples(db: AsyncSession, user_id: uuid.UUID, samples: list) -> int:
        values = [
            {
                "id": uuid.uuid4(),
                "user_id": user_id,
                "type_identifier": s.type_identifier,
                "value": s.value,
                "unit": s.unit,
                "start_date": s.start_date,
                "end_date": s.end_date,
                "source_name": s.source_name,
                "source_bundle_id": s.source_bundle_id,
                "device_name": s.device_name,
                "device_model": s.device_model,
                "metadata": s.metadata,
                "uuid": s.uuid,
            }
            for s in samples
        ]
        stmt = insert(QuantitySample).values(values)
        stmt = stmt.on_conflict_do_nothing(index_elements=["uuid"])
        result = await db.execute(stmt)
        return result.rowcount

    @staticmethod
    async def _sync_category_samples(db: AsyncSession, user_id: uuid.UUID, samples: list) -> int:
        values = [
            {
                "id": uuid.uuid4(),
                "user_id": user_id,
                "type_identifier": s.type_identifier,
                "value": s.value,
                "start_date": s.start_date,
                "end_date": s.end_date,
                "source_name": s.source_name,
                "source_bundle_id": s.source_bundle_id,
                "device_name": s.device_name,
                "device_model": s.device_model,
                "metadata": s.metadata,
                "uuid": s.uuid,
            }
            for s in samples
        ]
        stmt = insert(CategorySample).values(values)
        stmt = stmt.on_conflict_do_nothing(index_elements=["uuid"])
        result = await db.execute(stmt)
        return result.rowcount

    @staticmethod
    async def _sync_workouts(db: AsyncSession, user_id: uuid.UUID, workouts: list) -> int:
        synced = 0
        for w in workouts:
            # Check if workout already exists
            stmt = insert(Workout).values(
                id=uuid.uuid4(),
                user_id=user_id,
                workout_activity_type=w.workout_activity_type,
                duration=w.duration,
                total_distance=w.total_distance,
                total_distance_unit=w.total_distance_unit,
                total_energy_burned=w.total_energy_burned,
                total_energy_burned_unit=w.total_energy_burned_unit,
                start_date=w.start_date,
                end_date=w.end_date,
                source_name=w.source_name,
                source_bundle_id=w.source_bundle_id,
                device_name=w.device_name,
                device_model=w.device_model,
                metadata=w.metadata,
                uuid=w.uuid,
            )
            stmt = stmt.on_conflict_do_nothing(index_elements=["uuid"])
            stmt = stmt.returning(Workout.id)
            result = await db.execute(stmt)
            row = result.fetchone()

            if row is None:
                continue  # Already exists

            workout_id = row[0]
            synced += 1

            if w.events:
                event_values = [
                    {
                        "id": uuid.uuid4(),
                        "workout_id": workout_id,
                        "event_type": e.event_type,
                        "start_date": e.start_date,
                        "end_date": e.end_date,
                        "metadata": e.metadata,
                    }
                    for e in w.events
                ]
                await db.execute(insert(WorkoutEvent).values(event_values))

            if w.route_points:
                # Insert route points in batches to avoid oversized queries
                batch_size = 1000
                for i in range(0, len(w.route_points), batch_size):
                    batch = w.route_points[i : i + batch_size]
                    point_values = [
                        {
                            "id": uuid.uuid4(),
                            "workout_id": workout_id,
                            "latitude": p.latitude,
                            "longitude": p.longitude,
                            "altitude": p.altitude,
                            "timestamp": p.timestamp,
                            "horizontal_accuracy": p.horizontal_accuracy,
                            "vertical_accuracy": p.vertical_accuracy,
                            "speed": p.speed,
                            "course": p.course,
                        }
                        for p in batch
                    ]
                    await db.execute(insert(WorkoutRoutePoint).values(point_values))

        return synced

    @staticmethod
    async def _sync_correlations(db: AsyncSession, user_id: uuid.UUID, correlations: list) -> int:
        synced = 0
        for c in correlations:
            stmt = insert(Correlation).values(
                id=uuid.uuid4(),
                user_id=user_id,
                type_identifier=c.type_identifier,
                start_date=c.start_date,
                end_date=c.end_date,
                source_name=c.source_name,
                source_bundle_id=c.source_bundle_id,
                metadata=c.metadata,
                uuid=c.uuid,
            )
            stmt = stmt.on_conflict_do_nothing(index_elements=["uuid"])
            stmt = stmt.returning(Correlation.id)
            result = await db.execute(stmt)
            row = result.fetchone()

            if row is None:
                continue

            correlation_id = row[0]
            synced += 1

            if c.objects:
                obj_values = [
                    {
                        "id": uuid.uuid4(),
                        "correlation_id": correlation_id,
                        "type_identifier": o.type_identifier,
                        "value": o.value,
                        "unit": o.unit,
                    }
                    for o in c.objects
                ]
                await db.execute(insert(CorrelationObject).values(obj_values))

        return synced

    @staticmethod
    async def _sync_electrocardiograms(
        db: AsyncSession, user_id: uuid.UUID, ecgs: list
    ) -> int:
        synced = 0
        for e in ecgs:
            stmt = insert(Electrocardiogram).values(
                id=uuid.uuid4(),
                user_id=user_id,
                classification=e.classification,
                average_heart_rate=e.average_heart_rate,
                sampling_frequency=e.sampling_frequency,
                start_date=e.start_date,
                symptoms_status=e.symptoms_status,
                source_name=e.source_name,
                source_bundle_id=e.source_bundle_id,
                uuid=e.uuid,
            )
            stmt = stmt.on_conflict_do_nothing(index_elements=["uuid"])
            stmt = stmt.returning(Electrocardiogram.id)
            result = await db.execute(stmt)
            row = result.fetchone()

            if row is None:
                continue

            ecg_id = row[0]
            synced += 1

            if e.voltage_measurements:
                batch_size = 1000
                for i in range(0, len(e.voltage_measurements), batch_size):
                    batch = e.voltage_measurements[i : i + batch_size]
                    voltage_values = [
                        {
                            "id": uuid.uuid4(),
                            "ecg_id": ecg_id,
                            "voltage": v.voltage,
                            "time_since_start": v.time_since_start,
                        }
                        for v in batch
                    ]
                    await db.execute(insert(ECGVoltageMeasurement).values(voltage_values))

        return synced

    @staticmethod
    async def _sync_audiograms(db: AsyncSession, user_id: uuid.UUID, audiograms: list) -> int:
        synced = 0
        for a in audiograms:
            stmt = insert(Audiogram).values(
                id=uuid.uuid4(),
                user_id=user_id,
                start_date=a.start_date,
                source_name=a.source_name,
                source_bundle_id=a.source_bundle_id,
                uuid=a.uuid,
                metadata=a.metadata,
            )
            stmt = stmt.on_conflict_do_nothing(index_elements=["uuid"])
            stmt = stmt.returning(Audiogram.id)
            result = await db.execute(stmt)
            row = result.fetchone()

            if row is None:
                continue

            audiogram_id = row[0]
            synced += 1

            if a.sensitivity_points:
                point_values = [
                    {
                        "id": uuid.uuid4(),
                        "audiogram_id": audiogram_id,
                        "frequency": p.frequency,
                        "left_ear_sensitivity": p.left_ear_sensitivity,
                        "right_ear_sensitivity": p.right_ear_sensitivity,
                    }
                    for p in a.sensitivity_points
                ]
                await db.execute(insert(AudiogramSensitivityPoint).values(point_values))

        return synced

    @staticmethod
    async def _sync_clinical_records(
        db: AsyncSession, user_id: uuid.UUID, records: list
    ) -> int:
        values = [
            {
                "id": uuid.uuid4(),
                "user_id": user_id,
                "type_identifier": r.type_identifier,
                "fhir_resource_type": r.fhir_resource_type,
                "fhir_resource": r.fhir_resource,
                "display_name": r.display_name,
                "start_date": r.start_date,
                "source_name": r.source_name,
                "source_url": r.source_url,
                "uuid": r.uuid,
            }
            for r in records
        ]
        stmt = insert(ClinicalRecord).values(values)
        stmt = stmt.on_conflict_do_nothing(index_elements=["uuid"])
        result = await db.execute(stmt)
        return result.rowcount

    @staticmethod
    async def delete_user_data(db: AsyncSession, user_id: uuid.UUID) -> int:
        """Delete all health data for a user. Returns total records deleted."""
        total = 0
        for model in [
            QuantitySample,
            CategorySample,
            Workout,
            Correlation,
            Electrocardiogram,
            Audiogram,
            ClinicalRecord,
            SyncLog,
        ]:
            result = await db.execute(delete(model).where(model.user_id == user_id))
            total += result.rowcount
        return total
