from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text

from pulse_core.config import get_settings
from pulse_core.database import engine
from pulse_core.routes import router

settings = get_settings()


@asynccontextmanager
async def lifespan(_: FastAPI):
    yield
    await engine.dispose()


app = FastAPI(title=settings.app_name, version="0.1.0", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", "X-Correlation-ID"],
)


@app.get("/health/live", tags=["health"])
async def liveness():
    return {"status": "ok"}


@app.get("/health/ready", tags=["health"])
async def readiness():
    async with engine.connect() as connection:
        result = await connection.execute(
            text("""
                SELECT
                    to_regclass('core.users') IS NOT NULL
                    AND to_regclass('core.organizations') IS NOT NULL
                    AND to_regclass('core.memberships') IS NOT NULL
                    AND to_regclass('core.roles') IS NOT NULL
                    AND to_regclass('core.audit_logs') IS NOT NULL
            """)
        )
        schema_ready = result.scalar_one()
    if not schema_ready:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Pulse Core database migration is not applied",
        )
    return {"status": "ready"}


app.include_router(router, prefix=settings.api_v1_prefix)
