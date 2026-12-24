from functools import lru_cache

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    app_env: str = "local"
    app_name: str = "Pulse Core"
    api_v1_prefix: str = "/api/v1"
    database_url: str = "postgresql+asyncpg://pulse_api:change-me@localhost:5432/pulse"
    firebase_project_id: str = ""
    firebase_credentials_path: str = ""
    cors_origins: list[str] = Field(default_factory=lambda: ["http://localhost:3000"])
    log_level: str = "INFO"


@lru_cache
def get_settings() -> Settings:
    return Settings()
