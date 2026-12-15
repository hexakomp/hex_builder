"""Unified AI text-to-form endpoint."""

from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_company_db, get_master_db, resolve_company
from app.core.security import get_current_user
from app.models.company import AppUser
from app.models.master import Company
from app.schemas.ai import AIAssistRequest, AIAssistResponse
from app.services.ai_service import run_ai_assist

router = APIRouter(prefix="/api/v1/ai", tags=["ai"])


@router.post("/assist", response_model=AIAssistResponse)
async def ai_assist(
    payload: AIAssistRequest,
    company: Company = Depends(resolve_company),
    master_db: AsyncSession = Depends(get_master_db),
    company_db: AsyncSession = Depends(get_company_db),
    _: AppUser = Depends(get_current_user),
) -> AIAssistResponse:
    """Handle general Q&A (chat_reply) or form actions (open_and_fill, patch_form, module_locked)."""
    return await run_ai_assist(master_db, company_db, company, payload)
