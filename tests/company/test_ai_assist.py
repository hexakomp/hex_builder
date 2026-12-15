"""Tests for unified AI assistant endpoint (/api/v1/ai/assist) with mocked AsyncOpenAI."""

import json
from collections.abc import Awaitable, Callable
from types import SimpleNamespace
from typing import Any
from unittest.mock import AsyncMock

import pytest
from httpx import AsyncClient

from app.core.config import get_settings
from app.features.company.ai import service as ai_service


def _mock_openai_response(monkeypatch: pytest.MonkeyPatch, payload: dict[str, Any]) -> AsyncMock:
    """Mock AsyncOpenAI so zero real network calls are made."""
    create_mock = AsyncMock(
        return_value=SimpleNamespace(
            choices=[SimpleNamespace(message=SimpleNamespace(content=json.dumps(payload)))]
        )
    )
    mock_client = SimpleNamespace(
        chat=SimpleNamespace(completions=SimpleNamespace(create=create_mock))
    )
    monkeypatch.setattr(ai_service, "AsyncOpenAI", lambda **_kwargs: mock_client)
    return create_mock


async def test_ai_assist_actions_and_module_locked(
    async_client: AsyncClient,
    hexadmin_headers: dict[str, str],
    create_test_company: Callable[..., Awaitable[dict[str, Any]]],
    company_auth_headers: Callable[..., Awaitable[dict[str, str]]],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    """Verify chat_reply, open_and_fill, patch_form, and module_locked responses."""
    monkeypatch.setenv("LLM_API_KEY", "test-fake-key")
    get_settings.cache_clear()

    await async_client.post(
        "/api/v1/master/module-templates",
        headers=hexadmin_headers,
        json={
            "module_code": "sales",
            "name": "Sales",
            "blueprint_json": {
                "entities": [
                    {
                        "code": "invoices",
                        "label": "Invoices",
                        "fields": [
                            {"key": "customer", "label": "Customer", "field_type": "text"},
                            {"key": "amount", "label": "Amount", "field_type": "currency"},
                        ],
                        "views": [{"view_type": "form", "config_json": {}}],
                    }
                ]
            },
        },
    )
    await async_client.post(
        "/api/v1/master/module-templates",
        headers=hexadmin_headers,
        json={
            "module_code": "payroll",
            "name": "Payroll",
            "blueprint_json": {
                "entities": [
                    {
                        "code": "payslips",
                        "label": "Payslips",
                        "fields": [{"key": "employee", "label": "Employee", "field_type": "text"}],
                        "views": [{"view_type": "form", "config_json": {}}],
                    }
                ]
            },
        },
    )

    await create_test_company(company_id="acme-ai", subdomain="acme-ai")
    await async_client.patch(
        "/api/v1/master/companies/acme-ai/modules/sales",
        headers=hexadmin_headers,
        json={"is_active": True},
    )
    await async_client.patch(
        "/api/v1/master/companies/acme-ai/modules/payroll",
        headers=hexadmin_headers,
        json={"is_active": True},
    )
    await async_client.patch(
        "/api/v1/master/companies/acme-ai/modules/payroll",
        headers=hexadmin_headers,
        json={"is_active": False},
    )

    headers = await company_auth_headers(company_id="acme-ai")

    # 1. chat_reply
    _mock_openai_response(
        monkeypatch,
        {
            "action": "chat_reply",
            "reply": "Acme sells industrial widgets.",
            "target_entity": None,
            "patch_data": {},
        },
    )
    chat_resp = await async_client.post(
        "/api/v1/ai/assist",
        headers=headers,
        json={"text": "What does Acme sell?"},
    )
    assert chat_resp.status_code == 200
    assert chat_resp.json()["action"] == "chat_reply"
    assert chat_resp.json()["target_entity"] is None

    # 2. open_and_fill
    _mock_openai_response(
        monkeypatch,
        {
            "action": "open_and_fill",
            "reply": "Opened Invoices and filled customer and amount.",
            "target_entity": "invoices",
            "patch_data": {"customer": "Globex", "amount": 250.5},
        },
    )
    open_resp = await async_client.post(
        "/api/v1/ai/assist",
        headers=headers,
        json={"text": "Create an invoice for Globex for 250.50"},
    )
    assert open_resp.status_code == 200
    assert open_resp.json()["action"] == "open_and_fill"
    assert open_resp.json()["target_entity"] == "invoices"
    assert open_resp.json()["patch_data"]["customer"] == "Globex"

    # 3. patch_form (with active_entity)
    _mock_openai_response(
        monkeypatch,
        {
            "action": "patch_form",
            "reply": "Updated amount to 300.",
            "target_entity": "invoices",
            "patch_data": {"amount": 300},
        },
    )
    patch_resp = await async_client.post(
        "/api/v1/ai/assist",
        headers=headers,
        json={
            "text": "Change amount to 300",
            "active_entity": "invoices",
            "current_data": {"customer": "Globex", "amount": 250.5},
        },
    )
    assert patch_resp.status_code == 200
    assert patch_resp.json()["action"] == "patch_form"
    assert patch_resp.json()["patch_data"] == {"amount": 300}

    # 4. module_locked (handled deterministically before LLM when active_entity is locked)
    create_mock = _mock_openai_response(
        monkeypatch,
        {"action": "chat_reply", "reply": "should not be called", "target_entity": None},
    )
    locked_resp = await async_client.post(
        "/api/v1/ai/assist",
        headers=headers,
        json={"text": "Fill payslip", "active_entity": "payslips"},
    )
    assert locked_resp.status_code == 200
    assert locked_resp.json()["action"] == "module_locked"
    assert locked_resp.json()["target_entity"] == "payslips"
    create_mock.assert_not_awaited()
