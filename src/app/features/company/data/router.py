"""Dynamic CRUD endpoints for metadata-driven physical SQL tables."""

from typing import Any

from fastapi import APIRouter, Body, Depends, status
from hex_fastapi_core import PaginatedResponse
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_company_db, get_master_db, resolve_company
from app.core.security import get_current_user
from app.features.company.auth.models import AppUser
from app.features.company.data.schemas import RecordQueryRequest, RecordResponse
from app.features.company.data.service import (
    create_record,
    delete_record,
    get_record,
    patch_record,
    query_records,
)
from app.features.company.metadata.service import ensure_entity_unlocked, get_entity_fields
from app.features.master.models import Company

router = APIRouter(prefix="/api/v1/data", tags=["data"])


@router.post("/{entity_code}/query", response_model=PaginatedResponse[RecordResponse])
async def query_entity_records(
    entity_code: str,
    payload: RecordQueryRequest = Body(default_factory=RecordQueryRequest),
    company: Company = Depends(resolve_company),
    master_db: AsyncSession = Depends(get_master_db),
    company_db: AsyncSession = Depends(get_company_db),
    _: AppUser = Depends(get_current_user),
) -> PaginatedResponse[RecordResponse]:
    """Query physical table rows with search text, filters, and pagination."""
    await ensure_entity_unlocked(master_db, company_db, company.id, entity_code)
    return await query_records(company_db, entity_code, payload, company_id=company.id)


@router.post(
    "/{entity_code}",
    response_model=RecordResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_entity_record(
    entity_code: str,
    payload: dict[str, Any] = Body(...),
    company: Company = Depends(resolve_company),
    master_db: AsyncSession = Depends(get_master_db),
    company_db: AsyncSession = Depends(get_company_db),
    _: AppUser = Depends(get_current_user),
) -> RecordResponse:
    """Validate payload dynamically against SysField definitions and insert into physical table."""
    await ensure_entity_unlocked(master_db, company_db, company.id, entity_code)
    fields = await get_entity_fields(company_db, entity_code)
    return await create_record(company_db, entity_code, fields, payload, company_id=company.id)


@router.get("/{entity_code}/{record_id}", response_model=RecordResponse)
async def get_entity_record(
    entity_code: str,
    record_id: int,
    company: Company = Depends(resolve_company),
    master_db: AsyncSession = Depends(get_master_db),
    company_db: AsyncSession = Depends(get_company_db),
    _: AppUser = Depends(get_current_user),
) -> RecordResponse:
    """Fetch a single non-deleted record by ID from the entity's physical SQL table."""
    await ensure_entity_unlocked(master_db, company_db, company.id, entity_code)
    return await get_record(company_db, entity_code, record_id, company_id=company.id)


@router.patch("/{entity_code}/{record_id}", response_model=RecordResponse)
async def patch_entity_record(
    entity_code: str,
    record_id: int,
    payload: dict[str, Any] = Body(...),
    company: Company = Depends(resolve_company),
    master_db: AsyncSession = Depends(get_master_db),
    company_db: AsyncSession = Depends(get_company_db),
    _: AppUser = Depends(get_current_user),
) -> RecordResponse:
    """Partially update columns in the entity's physical SQL table."""
    await ensure_entity_unlocked(master_db, company_db, company.id, entity_code)
    fields = await get_entity_fields(company_db, entity_code)
    return await patch_record(
        company_db, entity_code, record_id, fields, payload, company_id=company.id
    )


@router.delete(
    "/{entity_code}/{record_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def delete_entity_record(
    entity_code: str,
    record_id: int,
    company: Company = Depends(resolve_company),
    master_db: AsyncSession = Depends(get_master_db),
    company_db: AsyncSession = Depends(get_company_db),
    _: AppUser = Depends(get_current_user),
) -> None:
    """Soft-delete a record in the entity's physical SQL table."""
    await ensure_entity_unlocked(master_db, company_db, company.id, entity_code)
    await delete_record(company_db, entity_code, record_id, company_id=company.id)
