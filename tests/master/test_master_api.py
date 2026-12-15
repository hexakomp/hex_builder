"""API tests for the Hexadmin Master Control Plane (/api/v1/master/...)."""

from collections.abc import Awaitable, Callable
from typing import Any

from httpx import AsyncClient
from sqlalchemy import text

from app.core.database import get_company_session_factory


async def test_master_login_and_route_protection(
    async_client: AsyncClient,
    create_test_company: Callable[..., Awaitable[dict[str, Any]]],
    company_auth_headers: Callable[..., Awaitable[dict[str, str]]],
) -> None:
    """Verify valid/invalid master login and 401/403 enforcement on master routes."""
    # Valid login
    ok_resp = await async_client.post(
        "/api/v1/master/auth/login",
        json={"user_id": "hexadmin", "password": "hexadmin123"},
    )
    assert ok_resp.status_code == 200
    body = ok_resp.json()
    assert body["role"] == "hexadmin"
    assert body["access_token"]

    # Invalid credentials
    bad_resp = await async_client.post(
        "/api/v1/master/auth/login",
        json={"user_id": "hexadmin", "password": "wrong-password"},
    )
    assert bad_resp.status_code == 401

    # Unauthenticated access to protected master route -> 401
    unauth_resp = await async_client.get("/api/v1/master/companies")
    assert unauth_resp.status_code == 401

    # Company JWT used on master route -> 403
    await create_test_company(company_id="comp-sec", subdomain="comp-sec")
    comp_headers = await company_auth_headers(company_id="comp-sec")
    forbidden_resp = await async_client.get(
        "/api/v1/master/companies",
        headers={"Authorization": comp_headers["Authorization"]},
    )
    assert forbidden_resp.status_code == 403


async def test_module_template_crud_and_inactive_cleanup(
    async_client: AsyncClient,
    hexadmin_headers: dict[str, str],
    create_test_company: Callable[..., Awaitable[dict[str, Any]]],
) -> None:
    """Test ModuleTemplate POST, GET, PUT (version++), and DELETE cleanup."""
    blueprint_v1 = {
        "entities": [
            {
                "code": "projects",
                "label": "Projects",
                "icon": "folder",
                "fields": [
                    {
                        "key": "title",
                        "label": "Title",
                        "field_type": "text",
                        "required": True,
                        "is_searchable": True,
                    }
                ],
                "views": [{"view_type": "form", "config_json": {"columns": 1}}],
            }
        ]
    }
    create_resp = await async_client.post(
        "/api/v1/master/module-templates",
        headers=hexadmin_headers,
        json={
            "module_code": "pm",
            "name": "Project Management",
            "description": "Manage projects",
            "blueprint_json": blueprint_v1,
        },
    )
    assert create_resp.status_code == 201
    assert create_resp.json()["version"] == 1

    # List templates
    list_resp = await async_client.get(
        "/api/v1/master/module-templates",
        headers=hexadmin_headers,
    )
    assert list_resp.status_code == 200
    assert any(t["module_code"] == "pm" for t in list_resp.json())

    # Update template -> version increments
    put_resp = await async_client.put(
        "/api/v1/master/module-templates/pm",
        headers=hexadmin_headers,
        json={
            "name": "Project Management v2",
            "description": "Updated",
            "blueprint_json": blueprint_v1,
        },
    )
    assert put_resp.status_code == 200
    assert put_resp.json()["version"] == 2

    # Create two companies: enable 'pm' on comp-active, leave inactive on comp-inactive
    await create_test_company(company_id="comp-active", subdomain="comp-active")
    await create_test_company(company_id="comp-inactive", subdomain="comp-inactive")

    enable_resp = await async_client.patch(
        "/api/v1/master/companies/comp-active/modules/pm",
        headers=hexadmin_headers,
        json={"is_active": True},
    )
    assert enable_resp.status_code == 200

    # Delete template -> inactive CompanyModule cleaned up, active CompanyModule remains
    del_resp = await async_client.delete(
        "/api/v1/master/module-templates/pm",
        headers=hexadmin_headers,
    )
    assert del_resp.status_code == 204

    companies_resp = await async_client.get(
        "/api/v1/master/companies",
        headers=hexadmin_headers,
    )
    assert companies_resp.status_code == 200
    by_id = {c["id"]: c for c in companies_resp.json()}
    active_mods = {m["module_code"]: m for m in by_id["comp-active"]["modules"]}
    inactive_mods = {m["module_code"]: m for m in by_id["comp-inactive"]["modules"]}
    assert "pm" in active_mods and active_mods["pm"]["is_active"] is True
    assert "pm" not in inactive_mods


async def test_company_onboarding_and_duplicate_rejection(
    async_client: AsyncClient,
    hexadmin_headers: dict[str, str],
) -> None:
    """Verify clean-slate company onboarding and 409 on duplicate company ID."""
    payload = {
        "id": "globex",
        "name": "Globex Corp",
        "subdomain": "globex",
        "admin_user_id": "admin",
        "admin_password": "password123",
        "admin_pin": "5678",
    }
    first = await async_client.post(
        "/api/v1/master/companies",
        headers=hexadmin_headers,
        json=payload,
    )
    assert first.status_code == 201
    data = first.json()
    assert data["id"] == "globex"
    assert data["modules"] == []

    dup = await async_client.post(
        "/api/v1/master/companies",
        headers=hexadmin_headers,
        json=payload,
    )
    assert dup.status_code == 409


async def test_module_toggle_idempotency_and_data_preservation(
    async_client: AsyncClient,
    hexadmin_headers: dict[str, str],
    create_test_company: Callable[..., Awaitable[dict[str, Any]]],
    company_auth_headers: Callable[..., Awaitable[dict[str, str]]],
) -> None:
    """Verify ON creates physical SQL table, idempotent ON/OFF, and OFF preserves data."""
    await async_client.post(
        "/api/v1/master/module-templates",
        headers=hexadmin_headers,
        json={
            "module_code": "crm",
            "name": "CRM",
            "blueprint_json": {
                "entities": [
                    {
                        "code": "leads",
                        "label": "Leads",
                        "fields": [
                            {"key": "name", "label": "Name", "field_type": "text", "required": True}
                        ],
                        "views": [{"view_type": "list", "config_json": {}}],
                    }
                ]
            },
        },
    )
    company = await create_test_company(company_id="acme-crm", subdomain="acme-crm")

    # Toggle ON twice (idempotent)
    on1 = await async_client.patch(
        "/api/v1/master/companies/acme-crm/modules/crm",
        headers=hexadmin_headers,
        json={"is_active": True},
    )
    assert on1.status_code == 200
    assert on1.json()["is_active"] is True

    on2 = await async_client.patch(
        "/api/v1/master/companies/acme-crm/modules/crm",
        headers=hexadmin_headers,
        json={"is_active": True},
    )
    assert on2.status_code == 200
    assert on2.json()["is_active"] is True

    # Insert a record while active
    comp_headers = await company_auth_headers(company_id="acme-crm")
    created = await async_client.post(
        "/api/v1/data/leads",
        headers=comp_headers,
        json={"name": "Jane Lead"},
    )
    assert created.status_code == 201

    # Toggle OFF twice (idempotent)
    off1 = await async_client.patch(
        "/api/v1/master/companies/acme-crm/modules/crm",
        headers=hexadmin_headers,
        json={"is_active": False},
    )
    assert off1.status_code == 200
    assert off1.json()["is_active"] is False

    off2 = await async_client.patch(
        "/api/v1/master/companies/acme-crm/modules/crm",
        headers=hexadmin_headers,
        json={"is_active": False},
    )
    assert off2.status_code == 200
    assert off2.json()["is_active"] is False

    # Physical SQL table and row are preserved in company_db
    session_factory = await get_company_session_factory(company["db_url"])
    async with session_factory() as db:
        count = (await db.execute(text("SELECT COUNT(*) FROM leads"))).scalar_one()
        assert count == 1


async def test_module_sync_and_custom_entity_field_lifecycle(
    async_client: AsyncClient,
    hexadmin_headers: dict[str, str],
    create_test_company: Callable[..., Awaitable[dict[str, Any]]],
    company_auth_headers: Callable[..., Awaitable[dict[str, str]]],
) -> None:
    """Verify template sync adds new fields and custom entity/field/delete works."""
    await async_client.post(
        "/api/v1/master/module-templates",
        headers=hexadmin_headers,
        json={
            "module_code": "inventory",
            "name": "Inventory",
            "blueprint_json": {
                "entities": [
                    {
                        "code": "items",
                        "label": "Items",
                        "fields": [
                            {"key": "sku", "label": "SKU", "field_type": "text", "required": True}
                        ],
                        "views": [{"view_type": "form", "config_json": {}}],
                    }
                ]
            },
        },
    )
    await create_test_company(company_id="acme-inv", subdomain="acme-inv")
    await async_client.patch(
        "/api/v1/master/companies/acme-inv/modules/inventory",
        headers=hexadmin_headers,
        json={"is_active": True},
    )

    # Update template with an extra field and sync
    await async_client.put(
        "/api/v1/master/module-templates/inventory",
        headers=hexadmin_headers,
        json={
            "name": "Inventory",
            "blueprint_json": {
                "entities": [
                    {
                        "code": "items",
                        "label": "Items",
                        "fields": [
                            {"key": "sku", "label": "SKU", "field_type": "text", "required": True},
                            {"key": "unit_cost", "label": "Unit Cost", "field_type": "currency"},
                        ],
                        "views": [{"view_type": "form", "config_json": {}}],
                    }
                ]
            },
        },
    )
    sync_resp = await async_client.post(
        "/api/v1/master/companies/acme-inv/modules/inventory/sync",
        headers=hexadmin_headers,
    )
    assert sync_resp.status_code == 200
    sync_data = sync_resp.json()
    assert sync_data["fields_added"] == 1
    assert sync_data["synced_version"] == 2

    # Custom entity creation, field addition, and entity deletion
    ent_resp = await async_client.post(
        "/api/v1/master/companies/acme-inv/entities",
        headers=hexadmin_headers,
        json={
            "module_code": "inventory",
            "code": "warehouses",
            "label": "Warehouses",
            "fields": [{"key": "code", "label": "Code", "field_type": "text", "required": True}],
            "views": [{"view_type": "list", "config_json": {}}],
        },
    )
    assert ent_resp.status_code == 201
    assert ent_resp.json()["fields_created"] == 1

    field_resp = await async_client.post(
        "/api/v1/master/companies/acme-inv/entities/warehouses/fields",
        headers=hexadmin_headers,
        json={"key": "city", "label": "City", "field_type": "text"},
    )
    assert field_resp.status_code == 201

    # Confirm new field works via company data endpoint
    comp_headers = await company_auth_headers(company_id="acme-inv")
    rec_resp = await async_client.post(
        "/api/v1/data/warehouses",
        headers=comp_headers,
        json={"code": "WH-01", "city": "Chennai"},
    )
    assert rec_resp.status_code == 201
    assert rec_resp.json()["data"]["city"] == "Chennai"

    del_ent_resp = await async_client.delete(
        "/api/v1/master/companies/acme-inv/entities/warehouses",
        headers=hexadmin_headers,
    )
    assert del_ent_resp.status_code == 204
