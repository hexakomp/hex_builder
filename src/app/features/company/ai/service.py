"""Unified AI coworker and text-to-form service using OpenAI-compatible chat completions."""

import json
from typing import Any

from openai import AsyncOpenAI
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.exceptions import NotFoundError, ValidationError
from app.features.company.ai.schemas import AIAssistRequest, AIAssistResponse
from app.features.company.metadata.models import SysEntity, SysField
from app.features.company.metadata.service import get_active_module_codes, get_entity_fields
from app.features.master.models import Company, SystemConfig


def _format_entity_schema(entity: SysEntity, fields: list[SysField]) -> dict[str, Any]:
    return {
        "entity_code": entity.code,
        "module_code": entity.module_code,
        "label": entity.label,
        "fields": [
            {
                "key": f.key,
                "label": f.label,
                "type": f.field_type,
                "required": f.required,
                "options": f.options_json,
            }
            for f in fields
        ],
    }


async def _get_master_ai_instruction(master_db: AsyncSession) -> str:
    """Fetch global master_ai_instruction from master_db.SystemConfig."""
    cfg = (
        await master_db.execute(
            select(SystemConfig).where(SystemConfig.key == "master_ai_instruction")
        )
    ).scalar_one_or_none()
    if cfg and cfg.value.strip():
        return cfg.value.strip()
    return "You are a helpful ERP Coworker & Copilot."


async def run_ai_assist(
    master_db: AsyncSession,
    company_db: AsyncSession,
    company: Company,
    payload: AIAssistRequest,
) -> AIAssistResponse:
    """Interpret natural language into chat_reply, open_and_fill, patch_form, or module_locked."""
    settings = get_settings()
    if not settings.LLM_API_KEY:
        raise ValidationError("LLM_API_KEY is not configured in environment")

    active_modules = await get_active_module_codes(master_db, company.id)
    master_ai_instruction = await _get_master_ai_instruction(master_db)
    company_context = (
        company.company_context or ""
    ).strip() or "No additional company context provided."

    all_entities = list(
        (await company_db.execute(select(SysEntity).order_by(SysEntity.id.asc()))).scalars().all()
    )
    all_fields = list(
        (
            await company_db.execute(
                select(SysField).order_by(SysField.sort_order.asc(), SysField.id.asc())
            )
        )
        .scalars()
        .all()
    )
    fields_by_entity: dict[str, list[SysField]] = {}
    for f in all_fields:
        fields_by_entity.setdefault(f.entity_code, []).append(f)

    unlocked_schemas = [
        _format_entity_schema(e, fields_by_entity.get(e.code, []))
        for e in all_entities
        if e.module_code in active_modules
    ]
    locked_entities = [
        {"entity_code": e.code, "module_code": e.module_code, "label": e.label}
        for e in all_entities
        if e.module_code not in active_modules
    ]

    base_context = (
        f"{master_ai_instruction}\n\n"
        f"Company Business Context:\n{company_context}\n\n"
        f"Unlocked Modules & Form Fields:\n{json.dumps(unlocked_schemas, indent=2)}"
    )

    if payload.active_entity:
        entity_stmt = select(SysEntity).where(SysEntity.code == payload.active_entity)
        entity = (await company_db.execute(entity_stmt)).scalar_one_or_none()
        if entity is None:
            raise NotFoundError(f"Entity '{payload.active_entity}' not found")
        if entity.module_code not in active_modules:
            return AIAssistResponse(
                action="module_locked",
                reply=(
                    f"Sorry, the '{entity.module_code}' module is currently locked for "
                    f"{company.name}. Please contact your administrator to enable it."
                ),
                target_entity=entity.code,
                patch_data={},
            )

        fields = await get_entity_fields(company_db, entity.code)
        active_schema = _format_entity_schema(entity, fields)
        system_prompt = (
            f"{base_context}\n\n"
            f"Currently Open Form ({entity.code}):\n{json.dumps(active_schema, indent=2)}\n\n"
            f"Current Form Data:\n{json.dumps(payload.current_data, indent=2)}\n\n"
            "Instructions:\n"
            "1. For greetings, general ERP questions, or questions about the company's products, "
            "policies, or workflows: "
            'set `action` to "chat_reply", `target_entity` to null, `patch_data` to {}, '
            "and answer helpfully in `reply` using Company Business Context.\n"
            "2. When asked to fill or edit fields on the open form: "
            'set `action` to "patch_form", `target_entity` to "' + entity.code + '", '
            "extract ONLY new or modified fields into `patch_data` (do NOT repeat unchanged "
            "fields from Current Form Data; respect dropdown `options` exactly and format dates "
            "as YYYY-MM-DD), and confirm what was filled/changed in `reply`.\n"
            "Respond strictly as a JSON object with keys:\n"
            '{"action": "chat_reply" | "patch_form", "reply": string, '
            '"target_entity": string | null, "patch_data": {...}}.'
        )
    else:
        system_prompt = (
            f"{base_context}\n\n"
            "Locked Modules/Entities (cannot be opened):\n"
            f"{json.dumps(locked_entities, indent=2)}\n\n"
            "Instructions:\n"
            "1. For greetings, general ERP questions, or questions about the company's products, "
            "policies, or workflows: "
            'set `action` to "chat_reply", `target_entity` to null, `patch_data` to {}, '
            "and answer helpfully in `reply` using Company Business Context.\n"
            "2. If asked to create or open a record for a LOCKED module/entity: "
            'set `action` to "module_locked", `target_entity` to that entity_code, '
            "`patch_data` to {}, and explain politely in `reply` that the module is locked.\n"
            "3. When asked to create a record for an unlocked entity: "
            'set `action` to "open_and_fill", `target_entity` to the matching `entity_code`, '
            "extract field values into `patch_data` matching the schema keys/types/dropdown "
            "options (dates as YYYY-MM-DD), and confirm what fields were filled in `reply`.\n"
            "Respond strictly as a JSON object with keys:\n"
            '{"action": "chat_reply" | "open_and_fill" | "module_locked", "reply": string, '
            '"target_entity": string | null, "patch_data": {...}}.'
        )

    client = AsyncOpenAI(
        base_url=settings.LLM_BASE_URL,
        api_key=settings.LLM_API_KEY,
    )
    completion = await client.chat.completions.create(
        model=settings.LLM_MODEL,
        temperature=0,
        response_format={"type": "json_object"},
        messages=[
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": payload.text},
        ],
    )
    raw_content = completion.choices[0].message.content or "{}"
    return AIAssistResponse.model_validate_json(raw_content)
