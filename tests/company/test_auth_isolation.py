"""Company auth and cross-company JWT isolation tests."""

from collections.abc import Awaitable, Callable
from typing import Any

from httpx import AsyncClient


async def test_company_auth_flows(
    async_client: AsyncClient,
    create_test_company: Callable[..., Awaitable[dict[str, Any]]],
) -> None:
    """Verify signup, password login, PIN login, refresh, and /users/me."""
    await create_test_company(company_id="alpha", subdomain="alpha")
    headers = {"X-Company-ID": "alpha"}

    # Signup
    signup_resp = await async_client.post(
        "/api/v1/auth/signup",
        headers=headers,
        json={
            "user_id": "alice",
            "password": "password123",
            "pin": "4321",
            "full_name": "Alice Smith",
            "role": "staff",
        },
    )
    assert signup_resp.status_code == 201
    signup_data = signup_resp.json()
    assert signup_data["user"]["user_id"] == "alice"
    assert signup_data["token"]["access_token"]

    # Password login
    login_resp = await async_client.post(
        "/api/v1/auth/login",
        headers=headers,
        json={"user_id": "alice", "password": "password123"},
    )
    assert login_resp.status_code == 200
    login_tokens = login_resp.json()
    assert login_tokens["auth_method"] == "password"

    # PIN login
    pin_resp = await async_client.post(
        "/api/v1/auth/login/pin",
        headers=headers,
        json={"user_id": "alice", "pin": "4321"},
    )
    assert pin_resp.status_code == 200
    pin_tokens = pin_resp.json()
    assert pin_tokens["auth_method"] == "pin"

    # Refresh token
    refresh_resp = await async_client.post(
        "/api/v1/auth/refresh",
        headers=headers,
        json={"refresh_token": login_tokens["refresh_token"]},
    )
    assert refresh_resp.status_code == 200
    refreshed_access = refresh_resp.json()["access_token"]
    assert refreshed_access

    # /users/me
    me_resp = await async_client.get(
        "/api/v1/users/me",
        headers={
            "Authorization": f"Bearer {refreshed_access}",
            "X-Company-ID": "alpha",
        },
    )
    assert me_resp.status_code == 200
    assert me_resp.json()["user_id"] == "alice"


async def test_cross_company_jwt_replay_rejected(
    async_client: AsyncClient,
    create_test_company: Callable[..., Awaitable[dict[str, Any]]],
) -> None:
    """Critical: Company A JWT sent with X-Company-ID: company-b must return 403 Forbidden."""
    await create_test_company(company_id="company-a", subdomain="company-a")
    await create_test_company(company_id="company-b", subdomain="company-b")

    login_resp = await async_client.post(
        "/api/v1/auth/login",
        headers={"X-Company-ID": "company-a"},
        json={"user_id": "admin", "password": "admin123"},
    )
    assert login_resp.status_code == 200
    tokens = login_resp.json()
    replay_headers = {
        "Authorization": f"Bearer {tokens['access_token']}",
        "X-Company-ID": "company-b",
    }

    me_resp = await async_client.get("/api/v1/users/me", headers=replay_headers)
    assert me_resp.status_code == 403

    bootstrap_resp = await async_client.get("/api/v1/bootstrap", headers=replay_headers)
    assert bootstrap_resp.status_code == 403

    refresh_resp = await async_client.post(
        "/api/v1/auth/refresh",
        headers={"X-Company-ID": "company-b"},
        json={"refresh_token": tokens["refresh_token"]},
    )
    assert refresh_resp.status_code == 403
