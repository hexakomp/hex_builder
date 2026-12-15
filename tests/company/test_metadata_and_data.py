"""Tests for metadata endpoints (/bootstrap, /views) and dynamic CRUD (/data)."""

from collections.abc import Awaitable, Callable
from decimal import Decimal
from typing import Any

from httpx import AsyncClient


async def _setup_sales_and_hr_modules(
    async_client: AsyncClient,
    hexadmin_headers: dict[str, str],
    company_id: str = "acme",
) -> None:
    """Create two module templates ('sales' and 'hr') and enable only 'sales'."""
    sales_bp = {
        "entities": [
            {
                "code": "invoices",
                "label": "Invoices",
                "icon": "receipt",
                "fields": [
                    {
                        "key": "invoice_no",
                        "label": "Invoice No",
                        "field_type": "text",
                        "required": True,
                        "is_searchable": True,
                        "sort_order": 1,
                    },
                    {
                        "key": "customer",
                        "label": "Customer",
                        "field_type": "text",
                        "required": True,
                        "is_searchable": True,
                        "sort_order": 2,
                    },
                    {
                        "key": "amount",
                        "label": "Amount",
                        "field_type": "currency",
                        "required": True,
                        "is_searchable": False,
                        "sort_order": 3,
                    },
                    {
                        "key": "status",
                        "label": "Status",
                        "field_type": "select",
                        "options_json": ["draft", "paid"],
                        "required": False,
                        "is_searchable": False,
                        "sort_order": 4,
                    },
                ],
                "views": [{"view_type": "form", "config_json": {"columns": 2}}],
            }
        ]
    }
    hr_bp = {
        "entities": [
            {
                "code": "employees",
                "label": "Employees",
                "icon": "users",
                "fields": [
                    {
                        "key": "full_name",
                        "label": "Full Name",
                        "field_type": "text",
                        "required": True,
                    }
                ],
                "views": [{"view_type": "form", "config_json": {"columns": 1}}],
            }
        ]
    }
    r1 = await async_client.post(
        "/api/v1/master/module-templates",
        headers=hexadmin_headers,
        json={"module_code": "sales", "name": "Sales", "blueprint_json": sales_bp},
    )
    assert r1.status_code == 201
    r2 = await async_client.post(
        "/api/v1/master/module-templates",
        headers=hexadmin_headers,
        json={"module_code": "hr", "name": "HR", "blueprint_json": hr_bp},
    )
    assert r2.status_code == 201

    # Enable both first so physical metadata exists for hr too, then lock hr
    for code in ("sales", "hr"):
        on_resp = await async_client.patch(
            f"/api/v1/master/companies/{company_id}/modules/{code}",
            headers=hexadmin_headers,
            json={"is_active": True},
        )
        assert on_resp.status_code == 200

    lock_resp = await async_client.patch(
        f"/api/v1/master/companies/{company_id}/modules/hr",
        headers=hexadmin_headers,
        json={"is_active": False},
    )
    assert lock_resp.status_code == 200


async def test_bootstrap_and_views_respect_module_entitlements(
    async_client: AsyncClient,
    hexadmin_headers: dict[str, str],
    create_test_company: Callable[..., Awaitable[dict[str, Any]]],
    company_auth_headers: Callable[..., Awaitable[dict[str, str]]],
) -> None:
    """Verify /bootstrap returns only active modules and /views enforces 403 when locked."""
    await create_test_company(company_id="acme-meta", subdomain="acme-meta")
    await _setup_sales_and_hr_modules(async_client, hexadmin_headers, company_id="acme-meta")
    headers = await company_auth_headers(company_id="acme-meta")

    boot_resp = await async_client.get("/api/v1/bootstrap", headers=headers)
    assert boot_resp.status_code == 200
    boot_data = boot_resp.json()
    module_codes = [m["module_code"] for m in boot_data["modules"]]
    assert module_codes == ["sales"]
    entity_codes = [e["code"] for e in boot_data["modules"][0]["entities"]]
    assert entity_codes == ["invoices"]

    # Active module view -> 200
    view_ok = await async_client.get("/api/v1/views/invoices/form", headers=headers)
    assert view_ok.status_code == 200
    assert view_ok.json()["entity_code"] == "invoices"
    assert len(view_ok.json()["fields"]) == 4

    # Locked module view -> 403
    view_locked = await async_client.get("/api/v1/views/employees/form", headers=headers)
    assert view_locked.status_code == 403


async def test_dynamic_entity_crud_precision_query_and_soft_delete(
    async_client: AsyncClient,
    hexadmin_headers: dict[str, str],
    create_test_company: Callable[..., Awaitable[dict[str, Any]]],
    company_auth_headers: Callable[..., Awaitable[dict[str, str]]],
) -> None:
    """Verify full dynamic CRUD lifecycle, extra=forbid, Decimal precision, query, soft delete."""
    await create_test_company(company_id="acme-crud", subdomain="acme-crud")
    await _setup_sales_and_hr_modules(async_client, hexadmin_headers, company_id="acme-crud")
    headers = await company_auth_headers(company_id="acme-crud")

    # 422 on extra unknown field (extra="forbid")
    extra_resp = await async_client.post(
        "/api/v1/data/invoices",
        headers=headers,
        json={
            "invoice_no": "INV-001",
            "customer": "Wayne Enterprises",
            "amount": "199.95",
            "unknown_field": "nope",
        },
    )
    assert extra_resp.status_code == 422

    # Valid POST with Decimal currency precision
    create_resp = await async_client.post(
        "/api/v1/data/invoices",
        headers=headers,
        json={
            "invoice_no": "INV-001",
            "customer": "Wayne Enterprises",
            "amount": "199.95",
            "status": "draft",
        },
    )
    assert create_resp.status_code == 201
    rec1 = create_resp.json()
    rec1_id = rec1["id"]
    assert Decimal(str(rec1["data"]["amount"])) == Decimal("199.95")

    # Second record for query/pagination/filter tests
    create2 = await async_client.post(
        "/api/v1/data/invoices",
        headers=headers,
        json={
            "invoice_no": "INV-002",
            "customer": "Stark Industries",
            "amount": "450.00",
            "status": "paid",
        },
    )
    assert create2.status_code == 201

    # GET /{id} -> 200 and 404
    get_ok = await async_client.get(f"/api/v1/data/invoices/{rec1_id}", headers=headers)
    assert get_ok.status_code == 200
    assert Decimal(str(get_ok.json()["data"]["amount"])) == Decimal("199.95")

    get_404 = await async_client.get("/api/v1/data/invoices/999999", headers=headers)
    assert get_404.status_code == 404

    # PATCH /{id} partial update
    patch_resp = await async_client.patch(
        f"/api/v1/data/invoices/{rec1_id}",
        headers=headers,
        json={"status": "paid"},
    )
    assert patch_resp.status_code == 200
    assert patch_resp.json()["data"]["status"] == "paid"
    assert patch_resp.json()["data"]["customer"] == "Wayne Enterprises"

    # POST /query: search on is_searchable fields
    search_resp = await async_client.post(
        "/api/v1/data/invoices/query",
        headers=headers,
        json={"search": "Wayne", "skip": 0, "limit": 10},
    )
    assert search_resp.status_code == 200
    assert search_resp.json()["total"] == 1
    assert search_resp.json()["items"][0]["id"] == rec1_id

    # POST /query: filters + pagination
    page_resp = await async_client.post(
        "/api/v1/data/invoices/query",
        headers=headers,
        json={"filters": {"status": "paid"}, "skip": 0, "limit": 1},
    )
    assert page_resp.status_code == 200
    assert page_resp.json()["total"] == 2
    assert len(page_resp.json()["items"]) == 1

    # DELETE /{id} (soft delete) -> excluded from GET and query
    del_resp = await async_client.delete(f"/api/v1/data/invoices/{rec1_id}", headers=headers)
    assert del_resp.status_code == 204

    after_get = await async_client.get(f"/api/v1/data/invoices/{rec1_id}", headers=headers)
    assert after_get.status_code == 404

    after_query = await async_client.post(
        "/api/v1/data/invoices/query",
        headers=headers,
        json={"skip": 0, "limit": 50},
    )
    assert after_query.status_code == 200
    remaining_ids = [item["id"] for item in after_query.json()["items"]]
    assert rec1_id not in remaining_ids
    assert len(remaining_ids) == 1
