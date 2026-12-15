"""Schemas for the Hexadmin Master Control Plane."""

from typing import Any

from hex_fastapi_core import BaseSchema
from pydantic import BaseModel, Field, field_validator


class MasterLoginRequest(BaseModel):
    """Credentials for POST /api/v1/master/auth/login."""

    user_id: str = Field(..., min_length=1, max_length=64)
    password: str = Field(..., min_length=1)


class MasterTokenResponse(BaseModel):
    """JWT token response for Hexadmin."""

    access_token: str
    token_type: str = "bearer"
    role: str = "hexadmin"


class CompanyModuleRead(BaseSchema):
    """Module entitlement status for a company."""

    module_code: str
    is_active: bool
    template_version: int = 1


class CompanyRead(BaseSchema):
    """Public company representation in the Master Control Plane."""

    id: str
    name: str
    subdomain: str
    db_url: str
    company_context: str | None = None
    modules: list[CompanyModuleRead] = Field(default_factory=list)


class CompanyCreateRequest(BaseModel):
    """Payload to onboard a new company via POST /api/v1/master/companies."""

    id: str = Field(..., min_length=2, max_length=64, pattern=r"^[a-z0-9][a-z0-9_-]*$")
    name: str = Field(..., min_length=1, max_length=200)
    subdomain: str = Field(..., min_length=2, max_length=100, pattern=r"^[a-z0-9][a-z0-9-]*$")
    db_url: str | None = Field(default=None, max_length=500)
    company_context: str | None = None
    admin_user_id: str = Field(default="admin", min_length=2, max_length=64)
    admin_password: str = Field(default="admin123", min_length=4)
    admin_full_name: str = Field(default="Company Admin", max_length=200)
    admin_pin: str = Field(default="1234", min_length=4, max_length=12)


class ModuleTemplateRead(BaseSchema):
    """Reusable module blueprint definition in master_db."""

    module_code: str
    name: str
    description: str
    version: int = 1
    blueprint_json: dict[str, Any] = Field(default_factory=dict)


class ModuleTemplateCreate(BaseModel):
    """Payload for POST /api/v1/master/module-templates."""

    module_code: str = Field(..., min_length=1, max_length=64, pattern=r"^[a-z][a-z0-9_]*$")
    name: str = Field(..., min_length=1, max_length=120)
    description: str = Field(default="")
    blueprint_json: dict[str, Any] = Field(default_factory=dict)

    @field_validator("blueprint_json")
    @classmethod
    def _validate_blueprint(cls, value: dict[str, Any]) -> dict[str, Any]:
        return _validate_blueprint_json(value)


class ModuleTemplateUpdate(BaseModel):
    """Payload for PUT /api/v1/master/module-templates/{module_code}."""

    name: str = Field(..., min_length=1, max_length=120)
    description: str = Field(default="")
    blueprint_json: dict[str, Any] = Field(default_factory=dict)

    @field_validator("blueprint_json")
    @classmethod
    def _validate_blueprint(cls, value: dict[str, Any]) -> dict[str, Any]:
        return _validate_blueprint_json(value)


class CompanyContextUpdate(BaseModel):
    """Payload for PATCH /api/v1/master/companies/{company_id}/context."""

    company_context: str | None = None


class AIInstructionResponse(BaseModel):
    """Global Master AI instruction response."""

    key: str = "master_ai_instruction"
    value: str


class AIInstructionUpdate(BaseModel):
    """Payload for PUT /api/v1/master/ai-instruction."""

    value: str


class MasterModuleStatusUpdate(BaseModel):
    """Payload for PATCH /api/v1/master/companies/{company_id}/modules/{module_code}."""

    is_active: bool


class MasterModuleToggleResponse(BaseSchema):
    """Response for PATCH /api/v1/master/companies/{company_id}/modules/{module_code}."""

    company_id: str
    module_code: str
    is_active: bool
    template_version: int = 1


class ModuleSyncResponse(BaseSchema):
    """Response for POST /api/v1/master/companies/{company_id}/modules/{module_code}/sync."""

    company_id: str
    module_code: str
    entities_added: int
    fields_added: int
    views_added: int
    synced_version: int


class MasterFieldCreate(BaseModel):
    """Field definition for entity creation or field addition."""

    key: str = Field(..., min_length=1, max_length=64, pattern=r"^[a-z][a-z0-9_]*$")
    label: str = Field(..., min_length=1, max_length=120)
    field_type: str = Field(..., min_length=1, max_length=32)
    options_json: list[str] | None = None
    required: bool = False
    is_searchable: bool = False
    sort_order: int = 0


class MasterViewCreate(BaseModel):
    """Optional view configuration when creating an entity."""

    view_type: str = Field(..., min_length=1, max_length=32)
    config_json: dict[str, Any] = Field(default_factory=dict)


class BlueprintEntityCreate(BaseModel):
    """Entity definition inside a ModuleTemplate blueprint_json."""

    code: str = Field(..., min_length=1, max_length=64, pattern=r"^[a-z][a-z0-9_]*$")
    label: str = Field(..., min_length=1, max_length=120)
    icon: str = Field(default="file-text", max_length=64)
    fields: list[MasterFieldCreate] = Field(default_factory=list)
    views: list[MasterViewCreate] = Field(default_factory=list)


def _validate_blueprint_json(value: dict[str, Any]) -> dict[str, Any]:
    """Validate optional entities/fields/views structure inside blueprint_json."""
    if not value or "entities" not in value:
        return value
    raw_entities = value["entities"]
    if not isinstance(raw_entities, list):
        raise ValueError("'entities' must be a list")
    for ent in raw_entities:
        BlueprintEntityCreate.model_validate(ent)
    return value


class MasterEntityCreateRequest(BaseModel):
    """Payload for POST /api/v1/master/companies/{company_id}/entities."""

    module_code: str = Field(..., min_length=1, max_length=64)
    code: str = Field(..., min_length=1, max_length=64, pattern=r"^[a-z][a-z0-9_]*$")
    label: str = Field(..., min_length=1, max_length=120)
    icon: str = Field(default="file-text", max_length=64)
    fields: list[MasterFieldCreate] = Field(default_factory=list)
    views: list[MasterViewCreate] = Field(default_factory=list)


class MasterEntityCreateResponse(BaseSchema):
    """Response after creating an entity, its views/fields, and physical SQL table."""

    company_id: str
    module_code: str
    code: str
    label: str
    icon: str
    fields_created: int
    views_created: int


class MasterFieldCreateResponse(BaseSchema):
    """Response after adding a SysField and altering the physical SQL table."""

    company_id: str
    entity_code: str
    key: str
    label: str
    field_type: str
    required: bool
    is_searchable: bool = False
    sort_order: int
