"""Idempotent clean-slate seed script for master_db only (hexadmin, AI config, module templates)."""

import asyncio
from typing import Any

from hex_fastapi_core import hash_secret
from sqlalchemy import select

from app.core.database import dispose_all_engines, master_engine, master_session_factory
from app.features.master.models import MasterBase, MasterUser, ModuleTemplate, SystemConfig

_ACCOUNTING_BLUEPRINT: dict[str, Any] = {
    "entities": [
        {
            "code": "invoices",
            "label": "Invoices",
            "icon": "receipt",
            "views": [
                {
                    "view_type": "list",
                    "config_json": {
                        "columns": [
                            "invoice_no",
                            "customer_name",
                            "amount",
                            "gst_percent",
                            "status",
                            "invoice_date",
                        ],
                        "default_sort": "invoice_date",
                    },
                },
                {
                    "view_type": "form",
                    "config_json": {
                        "layout": "two-column",
                        "submit_label": "Save Invoice",
                    },
                },
            ],
            "fields": [
                {
                    "key": "invoice_no",
                    "label": "Invoice #",
                    "field_type": "text",
                    "options_json": None,
                    "required": True,
                    "sort_order": 1,
                },
                {
                    "key": "customer_name",
                    "label": "Customer Name",
                    "field_type": "text",
                    "options_json": None,
                    "required": True,
                    "sort_order": 2,
                },
                {
                    "key": "description",
                    "label": "Description",
                    "field_type": "text",
                    "options_json": None,
                    "required": False,
                    "sort_order": 3,
                },
                {
                    "key": "amount",
                    "label": "Amount",
                    "field_type": "currency",
                    "options_json": None,
                    "required": True,
                    "sort_order": 4,
                },
                {
                    "key": "gst_percent",
                    "label": "GST %",
                    "field_type": "dropdown",
                    "options_json": ["0", "5", "12", "18"],
                    "required": True,
                    "sort_order": 5,
                },
                {
                    "key": "status",
                    "label": "Status",
                    "field_type": "dropdown",
                    "options_json": ["Draft", "Unpaid", "Paid"],
                    "required": True,
                    "sort_order": 6,
                },
                {
                    "key": "invoice_date",
                    "label": "Invoice Date",
                    "field_type": "date",
                    "options_json": None,
                    "required": True,
                    "sort_order": 7,
                },
            ],
        }
    ]
}

_TICKETS_BLUEPRINT: dict[str, Any] = {
    "entities": [
        {
            "code": "tickets",
            "label": "Support Tickets",
            "icon": "ticket",
            "views": [
                {
                    "view_type": "list",
                    "config_json": {
                        "columns": ["title", "customer_name", "priority", "status"],
                        "default_sort": "id",
                    },
                },
                {
                    "view_type": "form",
                    "config_json": {
                        "layout": "single-column",
                        "submit_label": "Save Ticket",
                    },
                },
                {
                    "view_type": "kanban",
                    "config_json": {
                        "group_by": "status",
                        "columns": ["Open", "In Progress", "Resolved"],
                        "card_title": "title",
                        "card_subtitle": "customer_name",
                        "badge_field": "priority",
                    },
                },
            ],
            "fields": [
                {
                    "key": "title",
                    "label": "Title",
                    "field_type": "text",
                    "options_json": None,
                    "required": True,
                    "sort_order": 1,
                },
                {
                    "key": "customer_name",
                    "label": "Customer Name",
                    "field_type": "text",
                    "options_json": None,
                    "required": True,
                    "sort_order": 2,
                },
                {
                    "key": "priority",
                    "label": "Priority",
                    "field_type": "dropdown",
                    "options_json": ["Low", "Medium", "High"],
                    "required": True,
                    "sort_order": 3,
                },
                {
                    "key": "status",
                    "label": "Status",
                    "field_type": "dropdown",
                    "options_json": ["Open", "In Progress", "Resolved"],
                    "required": True,
                    "sort_order": 4,
                },
                {
                    "key": "notes",
                    "label": "Notes",
                    "field_type": "textarea",
                    "options_json": None,
                    "required": False,
                    "sort_order": 5,
                },
            ],
        }
    ]
}


async def seed() -> None:
    """Initialize master_db with hexadmin, master AI instruction, and module templates."""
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

        templates_spec = [
            {
                "module_code": "accounting",
                "name": "Accounting",
                "description": (
                    "Manage customer invoices, GST percentages, payment statuses, "
                    "and billing records."
                ),
                "blueprint_json": _ACCOUNTING_BLUEPRINT,
            },
            {
                "module_code": "tickets",
                "name": "Ticket Management",
                "description": (
                    "Track customer support tickets with priority levels and "
                    "drag-and-drop Kanban boards."
                ),
                "blueprint_json": _TICKETS_BLUEPRINT,
            },
        ]
        for tmpl_data in templates_spec:
            existing_tmpl = (
                await master_db.execute(
                    select(ModuleTemplate).where(
                        ModuleTemplate.module_code == tmpl_data["module_code"]
                    )
                )
            ).scalar_one_or_none()
            if existing_tmpl is None:
                master_db.add(ModuleTemplate(**tmpl_data))

        await master_db.commit()

    await dispose_all_engines()
    print("Clean-slate seed completed: master.db initialized with hexadmin and 2 module templates.")


if __name__ == "__main__":
    asyncio.run(seed())
