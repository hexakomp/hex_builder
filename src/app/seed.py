"""Idempotent clean-slate seed script for master_db only (hexadmin and AI config)."""

import asyncio

from hex_fastapi_core import hash_secret
from sqlalchemy import select

from app.core.database import dispose_all_engines, master_engine, master_session_factory
from app.features.master.models import MasterBase, MasterUser, SystemConfig


async def seed() -> None:
    """Initialize master_db with hexadmin and default master AI instruction."""
    async with master_engine.begin() as conn:
        await conn.run_sync(MasterBase.metadata.create_all)

    async with master_session_factory() as master_db:
        hexadmin = (
            await master_db.execute(select(MasterUser).where(MasterUser.user_id == "hexadmin"))
        ).scalar_one_or_none()
        if hexadmin is None:
            master_db.add(
                MasterUser(
                    user_id="hexadmin",
                    password_hash=hash_secret("hexadmin123"),
                    is_active=True,
                )
            )

        master_instruction = (
            await master_db.execute(
                select(SystemConfig).where(SystemConfig.key == "master_ai_instruction")
            )
        ).scalar_one_or_none()
        if master_instruction is None:
            master_db.add(
                SystemConfig(
                    key="master_ai_instruction",
                    value=(
                        "You are Hex Builder ERP AI Assistant. "
                        "Follow the company context and extract accurate structured field values "
                        "matching the entity schema."
                    ),
                )
            )

        await master_db.commit()

    await dispose_all_engines()
    print("Clean-slate seed completed: master.db initialized with hexadmin and AI config.")


if __name__ == "__main__":
    asyncio.run(seed())
