from pydantic_settings import BaseSettings, SettingsConfigDict
from typing import Optional

class Settings(BaseSettings):
    PROJECT_NAME: str = "ParkinToday Backend"
    VERSION: str = "1.0.0"
    API_V1_STR: str = "/api/v1"
    
    # Master key used for HMAC derivation of individual bot keys.
    # Set MASTER_SECRET_KEY in backend/.env (git-ignored) for any real deployment;
    # this default is for local development and tests only.
    MASTER_SECRET_KEY: str = "dev-only-insecure-master-key-change-me"
    
    # Database Configuration (SQLite default for local dev, configurable to Supabase/PostgreSQL)
    DATABASE_URL: str = "sqlite:///./parkintoday.db"
    
    # 30-minute booking arrival window policy
    ARRIVAL_WINDOW_MINUTES: int = 30
    
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

settings = Settings()
