from typing import Annotated
from uuid import UUID

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession
from starlette.concurrency import run_in_threadpool

from pulse_core.database import get_session
from pulse_core.firebase import verify_id_token

bearer = HTTPBearer(auto_error=False)


async def get_current_user(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
    session: Annotated[AsyncSession, Depends(get_session)],
) -> UUID:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Bearer token required")
    try:
        claims = await run_in_threadpool(verify_id_token, credentials.credentials)
        subject = claims.get("uid")
        if not subject:
            raise ValueError("Firebase token has no uid")
        async with session.begin():
            result = await session.execute(
                text(
                    "SELECT core.resolve_external_user('firebase', :subject, :email, :name)"
                ),
                {
                    "subject": subject,
                    "email": claims.get("email"),
                    "name": claims.get("name"),
                },
            )
            user_id = result.scalar_one()
        return UUID(str(user_id))
    except HTTPException:
        raise
    except Exception as exc:
        # Do not expose provider, database, or token validation details to clients.
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid or unavailable identity"
        ) from exc
