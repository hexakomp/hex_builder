"""In-memory cache for reflected SQLAlchemy Table objects and dynamic Pydantic models."""

from pydantic import BaseModel
from sqlalchemy import Table

_table_cache: dict[tuple[str, str], Table] = {}
_model_cache: dict[tuple[str, str, bool], type[BaseModel]] = {}


def get_cached_table(company_id: str, entity_code: str) -> Table | None:
    """Return a cached reflected SQLAlchemy Table for (company_id, entity_code), if present."""
    return _table_cache.get((company_id, entity_code))


def set_cached_table(company_id: str, entity_code: str, table: Table) -> None:
    """Store a reflected SQLAlchemy Table in the cache."""
    _table_cache[(company_id, entity_code)] = table


def get_cached_model(
    company_id: str,
    entity_code: str,
    *,
    partial: bool = False,
) -> type[BaseModel] | None:
    """Return a cached dynamic Pydantic model for (company_id, entity_code, partial)."""
    return _model_cache.get((company_id, entity_code, partial))


def set_cached_model(
    company_id: str,
    entity_code: str,
    model: type[BaseModel],
    *,
    partial: bool = False,
) -> None:
    """Store a dynamic Pydantic model in the cache."""
    _model_cache[(company_id, entity_code, partial)] = model


def invalidate_entity_cache(company_id: str | None, entity_code: str) -> None:
    """Invalidate cached Table and Pydantic models for an entity (or across all companies)."""
    if company_id is None:
        table_keys = [k for k in _table_cache if k[1] == entity_code]
        for k in table_keys:
            _table_cache.pop(k, None)
        model_keys = [k for k in _model_cache if k[1] == entity_code]
        for k in model_keys:
            _model_cache.pop(k, None)
        return

    _table_cache.pop((company_id, entity_code), None)
    _model_cache.pop((company_id, entity_code, False), None)
    _model_cache.pop((company_id, entity_code, True), None)


def invalidate_company_cache(company_id: str) -> None:
    """Invalidate all cached Tables and Pydantic models for a company."""
    table_keys = [k for k in _table_cache if k[0] == company_id]
    for k in table_keys:
        _table_cache.pop(k, None)
    model_keys = [k for k in _model_cache if k[0] == company_id]
    for k in model_keys:
        _model_cache.pop(k, None)


def clear_metadata_cache() -> None:
    """Clear all cached Tables and dynamic Pydantic models."""
    _table_cache.clear()
    _model_cache.clear()
