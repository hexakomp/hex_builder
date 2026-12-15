"""Metadata schemas for bootstrap and view definitions."""

from typing import Any

from hex_fastapi_core import BaseSchema


class FieldSchema(BaseSchema):
    """Serialized SysField definition."""

    key: str
    label: str
    field_type: str
    options_json: list[str] | None = None
    required: bool = False
    is_searchable: bool = False
    sort_order: int = 0


class EntityNavItem(BaseSchema):
    """Navigation item representing an unlocked SysEntity."""

    module_code: str
    code: str
    label: str
    icon: str


class ModuleSchema(BaseSchema):
    """Unlocked module with its entities."""

    module_code: str
    entities: list[EntityNavItem]


class BootstrapResponse(BaseSchema):
    """Response for GET /api/v1/bootstrap."""

    company_id: str
    company_name: str
    modules: list[ModuleSchema]
    entities: list[EntityNavItem]


class ViewConfigResponse(BaseSchema):
    """Response for GET /api/v1/views/{entity_code}/{view_type}."""

    entity_code: str
    view_type: str
    config_json: dict[str, Any]
    fields: list[FieldSchema]
