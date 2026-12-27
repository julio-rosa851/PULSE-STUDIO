"""Smoke test for tenant isolation using a non-owner PostgreSQL runtime role."""
import asyncio
import os
from uuid import uuid4

import asyncpg


async def main() -> None:
    connection = await asyncpg.connect(
        host=os.getenv("PGHOST", "127.0.0.1"),
        port=int(os.getenv("PGPORT", "5432")),
        user=os.environ["PGUSER"],
        password=os.environ["PGPASSWORD"],
        database=os.environ["PGDATABASE"],
    )
    try:
        await connection.execute("""
            DO $role$
            BEGIN
                IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pulse_api') THEN
                    CREATE ROLE pulse_api NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS;
                END IF;
            END
            $role$;
        """)
        await connection.execute("GRANT USAGE ON SCHEMA core TO pulse_api")
        await connection.execute("""
            GRANT SELECT ON core.users, core.organizations, core.memberships,
                core.roles, core.permissions, core.role_permissions,
                core.membership_roles, core.product_installations,
                core.sharing_grants, core.audit_logs TO pulse_api
        """)
        await connection.execute("""
            GRANT EXECUTE ON FUNCTION core.resolve_external_user(text, text, text, text) TO pulse_api;
            GRANT EXECUTE ON FUNCTION core.create_organization(text, text) TO pulse_api;
            GRANT EXECUTE ON FUNCTION core.current_user_id() TO pulse_api;
            GRANT EXECUTE ON FUNCTION core.current_tenant_id() TO pulse_api;
            GRANT EXECUTE ON FUNCTION core.has_org_permission(uuid, text) TO pulse_api;
        """)

        user_one_key = str(uuid4())
        user_two_key = str(uuid4())
        async with connection.transaction():
            user_one = await connection.fetchval(
                "SELECT core.resolve_external_user('firebase', $1, $2, $3)",
                f"ci-{user_one_key}", "one@example.invalid", "CI User One",
            )
            user_two = await connection.fetchval(
                "SELECT core.resolve_external_user('firebase', $1, $2, $3)",
                f"ci-{user_two_key}", "two@example.invalid", "CI User Two",
            )
            await connection.execute("SELECT set_config('app.user_id', $1, true)", str(user_one))
            tenant_one = await connection.fetchval(
                "SELECT core.create_organization($1, $2)", "CI Tenant One", f"ci-one-{user_one_key}"
            )
            await connection.execute("SELECT set_config('app.user_id', $1, true)", str(user_two))
            tenant_two = await connection.fetchval(
                "SELECT core.create_organization($1, $2)", "CI Tenant Two", f"ci-two-{user_two_key}"
            )

            await connection.execute("SET LOCAL ROLE pulse_api")
            await connection.execute("SELECT set_config('app.user_id', $1, true)", str(user_one))
            await connection.execute("SELECT set_config('app.tenant_id', $1, true)", str(tenant_one))

            visible_users = await connection.fetch("SELECT id FROM core.users")
            assert {row["id"] for row in visible_users} == {user_one}, (
                "RLS exposed another user's profile"
            )
            visible_orgs = await connection.fetch("SELECT id FROM core.organizations")
            assert {row["id"] for row in visible_orgs} == {tenant_one}, (
                "RLS exposed another tenant's organization"
            )
            visible_roles = await connection.fetchval(
                "SELECT count(*) FROM core.roles WHERE tenant_id = $1", tenant_two
            )
            assert visible_roles == 0, "RLS exposed another tenant's roles"

            created_tenant = await connection.fetchval(
                "SELECT core.create_organization($1, $2)",
                "Created by runtime", f"ci-runtime-{user_one_key}",
            )
            await connection.execute(
                "SELECT set_config('app.tenant_id', $1, true)", str(created_tenant)
            )
            audit_count = await connection.fetchval(
                "SELECT count(*) FROM core.audit_logs WHERE tenant_id = $1", created_tenant
            )
            assert audit_count == 1, "Expected one visible organization audit record"

            flags = await connection.fetchrow(
                "SELECT rolsuper, rolbypassrls FROM pg_roles WHERE rolname = current_user"
            )
            assert flags["rolsuper"] is False and flags["rolbypassrls"] is False
            print("PostgreSQL tenant isolation smoke test: PASS")
    finally:
        await connection.close()


if __name__ == "__main__":
    asyncio.run(main())
