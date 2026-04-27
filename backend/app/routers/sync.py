import logging

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.models.health_data import SyncLog
from app.models.user import User
from app.schemas.health_data import SyncLogResponse, SyncRequest, SyncResponse
from app.services.auth import get_current_user
from app.services.sync import SyncService

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/sync", tags=["sync"])


@router.post("/", response_model=SyncResponse)
async def sync_health_data(
    sync_request: SyncRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Receive and store a batch of health data from the iOS app.

    This is the main sync endpoint. The client sends all new/changed health
    data since the last sync anchor. Records are inserted idempotently using
    ON CONFLICT DO NOTHING on the HealthKit UUID.
    """
    try:
        result = await SyncService.process_sync(db, current_user.id, sync_request)
        return result
    except Exception as e:
        logger.exception("Sync endpoint error")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Sync failed: {str(e)}",
        )


@router.get("/status", response_model=SyncLogResponse | None)
async def get_sync_status(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Get the most recent sync log entry for the current user."""
    result = await db.execute(
        select(SyncLog)
        .where(SyncLog.user_id == current_user.id)
        .order_by(SyncLog.started_at.desc())
        .limit(1)
    )
    sync_log = result.scalar_one_or_none()
    return sync_log


@router.get("/history", response_model=list[SyncLogResponse])
async def get_sync_history(
    limit: int = 20,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """List recent sync history for the current user."""
    result = await db.execute(
        select(SyncLog)
        .where(SyncLog.user_id == current_user.id)
        .order_by(SyncLog.started_at.desc())
        .limit(limit)
    )
    return result.scalars().all()


@router.delete("/data", status_code=status.HTTP_200_OK)
async def delete_all_data(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Delete all health data for the current user. Used before a full re-sync."""
    total_deleted = await SyncService.delete_user_data(db, current_user.id)
    return {"deleted_records": total_deleted, "message": "All health data deleted"}
