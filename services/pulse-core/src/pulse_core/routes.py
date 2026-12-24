from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from pulse_core.auth import get_current_user
from pulse_core.database import get_session, set_request_context
from pulse_core.schemas import OrganizationCreate, OrganizationRead, UserProfile

router = APIRouter()
Db = Annotated[AsyncSession, Depends(get_session)]
CurrentUser = Annotated[UUID, Depends(get_current_user)]


@router.get("/me", response_model=UserProfile)
async def read_me(user_id: CurrentUser, session: Db):
    async with session.begin():
        await set_request_context(session, str(user_id))
        result = await session.execute(
            text("SELECT id, email, display_name, status FROM core.users WHERE id = :user_id"),
            {"user_id": user_id},
        )
        row = result.mappings().one_or_none()
        if row is None:
            raise HTTPException(status_code=404, detail="User profile not found")
        return UserProfile(**row)


@router.get("/organizations", response_model=list[OrganizationRead])
async def list_organizations(user_id: CurrentUser, session: Db):
    async with session.begin():
        await set_request_context(session, str(user_id))
        result = await session.execute(
            text("""
                SELECT o.id, o.name, o.slug, o.status, o.created_at
                FROM core.organizations AS o
                JOIN core.memberships AS m ON m.tenant_id = o.id
                WHERE m.user_id = :user_id AND m.status = 'active'
                  AND o.status = 'active'
                ORDER BY o.created_at DESC
            """),
            {"user_id": user_id},
        )
        return [OrganizationRead(**row) for row in result.mappings().all()]


@router.post(
    "/organizations",
    response_model=OrganizationRead,
    status_code=status.HTTP_201_CREATED,
)
async def create_organization(payload: OrganizationCreate, user_id: CurrentUser, session: Db):
    try:
        async with session.begin():
            await set_request_context(session, str(user_id))
            created = await session.execute(
                text("SELECT core.create_organization(:name, :slug)"),
                {"name": payload.name.strip(), "slug": payload.slug},
            )
            tenant_id = created.scalar_one()
            await set_request_context(session, str(user_id), str(tenant_id))
            result = await session.execute(
                text("""
                    SELECT id, name, slug, status, created_at
                    FROM core.organizations WHERE id = :tenant_id
                """),
                {"tenant_id": tenant_id},
            )
            row = result.mappings().one()
            return OrganizationRead(**row)
    except IntegrityError as exc:
        sqlstate = getattr(exc.orig, "sqlstate", None)
        if sqlstate == "23505":
            raise HTTPException(status_code=409, detail="Organization slug already exists") from exc
        if sqlstate == "23514":
            raise HTTPException(
                status_code=422, detail="Organization data violates a validation rule"
            ) from exc
        raise
