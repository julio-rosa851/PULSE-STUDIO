from typing import Annotated
from uuid import UUID

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import text
from sqlalchemy.exc import DBAPIError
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
        # Firebase Admin verifies the token before either subject claim is trusted.
        subject = claims.get("uid") or claims.get("sub")
        if not subject:
            raise ValueError("Firebase token has no subject")
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid Firebase identity token"
        ) from exc

    try:
        async with session.begin():
            result = await session.execute(
                text("SELECT core.resolve_external_user('firebase', :subject, :email, :name)"),
                {
                    "subject": subject,
                    "email": claims.get("email"),
                    "name": claims.get("name"),
                },
            )
            user_id = result.scalar_one()
        return UUID(str(user_id))
    except DBAPIError as exc:
        sqlstate = getattr(exc.orig, "sqlstate", None)
        if sqlstate == "28000":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN, detail="Identity is not authorized"
            ) from exc
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Identity service temporarily unavailable",
        ) from exc
