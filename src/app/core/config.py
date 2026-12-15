"""Application settings loaded from environment / .env file."""

from functools import lru_cache

from hex_fastapi_core import AuthConfig
from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Host application configuration."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    APP_NAME: str = "Hex Builder ERP"
    DEBUG: bool = False

    # Two-tier database (SQLite fallback for local dev; override with postgresql+asyncpg:// in .env)
    MASTER_DATABASE_URL: str = "sqlite+aiosqlite:///./data/master.db"
    COMPANY_DB_DIR: str = "./data/companies"
    MAX_COMPANY_ENGINES: int = Field(default=50, ge=1)

    # JWT Authentication
    JWT_SECRET_KEY: str = Field(
        default="dev-only-insecure-secret-key-change-in-production-32bytes",
        min_length=32,
    )
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    REFRESH_TOKEN_EXPIRE_DAYS: int = 30

    # OpenAI-compatible LLM configuration
    LLM_BASE_URL: str = "https://api.openai.com/v1"
    LLM_API_KEY: str = ""
    LLM_MODEL: str = "gpt-4o-mini"

    # CORS
    CORS_ORIGINS: list[str] = ["*"]

    def to_auth_config(self) -> AuthConfig:
        """Build hex_fastapi_core AuthConfig from settings."""
        return AuthConfig(
            secret_key=self.JWT_SECRET_KEY,
            algorithm=self.JWT_ALGORITHM,
            access_token_expire_minutes=self.ACCESS_TOKEN_EXPIRE_MINUTES,
            refresh_token_expire_days=self.REFRESH_TOKEN_EXPIRE_DAYS,
        )


@lru_cache
def get_settings() -> Settings:
    """Return cached application settings instance."""
    return Settings()
