BEGIN;
CREATE SCHEMA IF NOT EXISTS core;
CREATE OR REPLACE FUNCTION core.current_user_id() RETURNS uuid LANGUAGE sql STABLE AS $$ SELECT NULLIF(current_setting('app.user_id', true), '')::uuid $$;
CREATE OR REPLACE FUNCTION core.current_tenant_id() RETURNS uuid LANGUAGE sql STABLE AS $$ SELECT NULLIF(current_setting('app.tenant_id', true), '')::uuid $$;

CREATE TABLE core.users (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 auth_provider text NOT NULL DEFAULT 'firebase',
 external_subject text NOT NULL,
 email text,
 display_name text,
 status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','suspended','deleted')),
 created_at timestamptz NOT NULL DEFAULT now(),
 updated_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(auth_provider, external_subject)
);
CREATE TABLE core.organizations (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 name text NOT NULL CHECK(length(trim(name)) BETWEEN 2 AND 160),
 slug text NOT NULL UNIQUE CHECK(slug ~ '^[a-z0-9][a-z0-9-]{1,62}$'),
 status text NOT NULL DEFAULT 'active' CHECK(status IN ('active','suspended','closed')),
 created_by uuid NOT NULL REFERENCES core.users(id),
 created_at timestamptz NOT NULL DEFAULT now(),
 updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE core.memberships (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 tenant_id uuid NOT NULL REFERENCES core.organizations(id) ON DELETE CASCADE,
 user_id uuid NOT NULL REFERENCES core.users(id) ON DELETE RESTRICT,
 status text NOT NULL DEFAULT 'active' CHECK(status IN ('invited','active','suspended','removed')),
 joined_at timestamptz,
 created_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(tenant_id,user_id),
 UNIQUE(tenant_id,id)
);
CREATE TABLE core.roles (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 tenant_id uuid NOT NULL REFERENCES core.organizations(id) ON DELETE CASCADE,
 role_key text NOT NULL,
 display_name text NOT NULL,
 is_system boolean NOT NULL DEFAULT false,
 created_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(tenant_id,role_key),
 UNIQUE(tenant_id,id)
);
CREATE TABLE core.permissions (
 permission_key text PRIMARY KEY,
 description text NOT NULL
);
CREATE TABLE core.role_permissions (
 tenant_id uuid NOT NULL,
 role_id uuid NOT NULL,
 permission_key text NOT NULL REFERENCES core.permissions(permission_key),
 PRIMARY KEY(tenant_id,role_id,permission_key),
 FOREIGN KEY(tenant_id,role_id) REFERENCES core.roles(tenant_id,id) ON DELETE CASCADE
);
CREATE TABLE core.membership_roles (
 tenant_id uuid NOT NULL,
 membership_id uuid NOT NULL,
 role_id uuid NOT NULL,
 granted_by uuid REFERENCES core.users(id),
 granted_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(tenant_id,membership_id,role_id),
 FOREIGN KEY(tenant_id,membership_id) REFERENCES core.memberships(tenant_id,id) ON DELETE CASCADE,
 FOREIGN KEY(tenant_id,role_id) REFERENCES core.roles(tenant_id,id) ON DELETE CASCADE
);
CREATE TABLE core.product_installations (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 tenant_id uuid NOT NULL REFERENCES core.organizations(id) ON DELETE CASCADE,
 product_key text NOT NULL CHECK(product_key IN ('food','erp','crm','commerce','rh','seller-ai','decision-engine','automations','verify')),
 status text NOT NULL DEFAULT 'active' CHECK(status IN ('active','paused','cancelled')),
 installed_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(tenant_id,product_key),
 UNIQUE(tenant_id,id)
);
CREATE TABLE core.sharing_grants (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 tenant_id uuid NOT NULL REFERENCES core.organizations(id) ON DELETE CASCADE,
 source_product text NOT NULL,
 consumer_product text NOT NULL,
 resource_key text NOT NULL,
 scopes text[] NOT NULL CHECK(cardinality(scopes)>0),
 purpose text NOT NULL CHECK(length(trim(purpose)) BETWEEN 3 AND 500),
 allowed_fields text[],
 denied_fields text[] NOT NULL DEFAULT '{}',
 status text NOT NULL DEFAULT 'active' CHECK(status IN ('active','revoked','expired')),
 created_by uuid NOT NULL REFERENCES core.users(id),
 approved_by uuid REFERENCES core.users(id),
 starts_at timestamptz NOT NULL DEFAULT now(),
 expires_at timestamptz,
 revoked_at timestamptz,
 created_at timestamptz NOT NULL DEFAULT now(),
 CHECK(source_product <> consumer_product),
 CHECK(expires_at IS NULL OR expires_at > starts_at),
 CHECK(status <> 'revoked' OR revoked_at IS NOT NULL),
 UNIQUE(tenant_id,id)
);
CREATE TABLE core.audit_logs (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 tenant_id uuid NOT NULL REFERENCES core.organizations(id) ON DELETE CASCADE,
 actor_user_id uuid REFERENCES core.users(id),
 actor_service text,
 action text NOT NULL,
 resource_type text NOT NULL,
 resource_id text,
 outcome text NOT NULL CHECK(outcome IN ('success','denied','failure')),
 correlation_id text,
 metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
 occurred_at timestamptz NOT NULL DEFAULT now(),
 CHECK(actor_user_id IS NOT NULL OR actor_service IS NOT NULL)
);
CREATE INDEX memberships_user_status_idx ON core.memberships(user_id,status);
CREATE INDEX sharing_grants_lookup_idx ON core.sharing_grants(tenant_id,consumer_product,source_product,resource_key,status);
CREATE INDEX audit_logs_tenant_time_idx ON core.audit_logs(tenant_id,occurred_at DESC);

INSERT INTO core.permissions(permission_key,description) VALUES
 ('organization.read','Read organization profile'),
 ('organization.manage','Update organization and settings'),
 ('members.read','List organization members'),
 ('members.manage','Invite, suspend and remove members'),
 ('roles.manage','Manage role assignments'),
 ('sharing.read','Read product sharing grants'),
 ('sharing.manage','Create, approve and revoke sharing grants'),
 ('products.manage','Manage product installations'),
 ('audit.read','Read organization audit records')
ON CONFLICT DO NOTHING;

CREATE OR REPLACE FUNCTION core.has_org_permission(p_tenant_id uuid,p_permission text)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog,core AS $$
 SELECT EXISTS (
  SELECT 1 FROM core.memberships m
  JOIN core.membership_roles mr ON mr.tenant_id=m.tenant_id AND mr.membership_id=m.id
  JOIN core.role_permissions rp ON rp.tenant_id=mr.tenant_id AND rp.role_id=mr.role_id
  WHERE m.tenant_id=p_tenant_id AND m.user_id=core.current_user_id()
    AND m.status='active' AND rp.permission_key=p_permission
 )
$$;

-- Resolve the local user only after the backend has validated the external identity token.
-- The external subject is never accepted directly from an untrusted client.
CREATE OR REPLACE FUNCTION core.resolve_external_user(
 p_auth_provider text,
 p_external_subject text,
 p_email text DEFAULT NULL,
 p_display_name text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, core
AS $$
DECLARE
 v_user_id uuid;
BEGIN
 IF p_auth_provider <> 'firebase'
    OR p_external_subject IS NULL
    OR length(trim(p_external_subject)) = 0 THEN
  RAISE EXCEPTION 'valid external identity required' USING ERRCODE='28000';
 END IF;

 INSERT INTO core.users(auth_provider, external_subject, email, display_name)
 VALUES(p_auth_provider, p_external_subject, p_email, p_display_name)
 ON CONFLICT(auth_provider, external_subject)
 DO UPDATE SET
  email = EXCLUDED.email,
  display_name = EXCLUDED.display_name,
  updated_at = now()
 WHERE core.users.status = 'active'
 RETURNING id INTO v_user_id;

 IF v_user_id IS NULL THEN
  RAISE EXCEPTION 'user is suspended or unavailable' USING ERRCODE='28000';
 END IF;
 RETURN v_user_id;
END;
$$;

CREATE OR REPLACE FUNCTION core.create_organization(p_name text,p_slug text)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,core AS $$
DECLARE
 v_user_id uuid := core.current_user_id();
 v_tenant_id uuid;
 v_owner uuid;
 v_admin uuid;
 v_member uuid;
 v_membership uuid;
BEGIN
 IF v_user_id IS NULL OR NOT EXISTS(SELECT 1 FROM core.users WHERE id=v_user_id AND status='active') THEN
  RAISE EXCEPTION 'active authenticated user required' USING ERRCODE='28000';
 END IF;
 INSERT INTO core.organizations(name,slug,created_by) VALUES(p_name,lower(p_slug),v_user_id) RETURNING id INTO v_tenant_id;
 INSERT INTO core.roles(tenant_id,role_key,display_name,is_system) VALUES(v_tenant_id,'owner','Owner',true) RETURNING id INTO v_owner;
 INSERT INTO core.roles(tenant_id,role_key,display_name,is_system) VALUES(v_tenant_id,'admin','Administrator',true) RETURNING id INTO v_admin;
 INSERT INTO core.roles(tenant_id,role_key,display_name,is_system) VALUES(v_tenant_id,'member','Member',true) RETURNING id INTO v_member;
 INSERT INTO core.role_permissions(tenant_id,role_id,permission_key) SELECT v_tenant_id,v_owner,permission_key FROM core.permissions;
 INSERT INTO core.role_permissions(tenant_id,role_id,permission_key) SELECT v_tenant_id,v_admin,permission_key FROM core.permissions WHERE permission_key <> 'organization.manage';
 INSERT INTO core.role_permissions(tenant_id,role_id,permission_key) VALUES(v_tenant_id,v_member,'organization.read');
 INSERT INTO core.memberships(tenant_id,user_id,status,joined_at) VALUES(v_tenant_id,v_user_id,'active',now()) RETURNING id INTO v_membership;
 INSERT INTO core.membership_roles(tenant_id,membership_id,role_id,granted_by) VALUES(v_tenant_id,v_membership,v_owner,v_user_id);
 INSERT INTO core.audit_logs(tenant_id,actor_user_id,action,resource_type,resource_id,outcome)
 VALUES(v_tenant_id,v_user_id,'organization.created','organization',v_tenant_id::text,'success');
 RETURN v_tenant_id;
END $$;

DO $$
DECLARE t text;
BEGIN
 FOREACH t IN ARRAY ARRAY['memberships','roles','role_permissions','membership_roles','product_installations','sharing_grants','audit_logs']
 LOOP
  EXECUTE format('ALTER TABLE core.%I ENABLE ROW LEVEL SECURITY',t);
 END LOOP;
END $$;
ALTER TABLE core.organizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.users ENABLE ROW LEVEL SECURITY;

CREATE POLICY users_read_self ON core.users FOR SELECT USING(id=core.current_user_id());
CREATE POLICY organizations_read_member ON core.organizations FOR SELECT USING(
 EXISTS(SELECT 1 FROM core.memberships m WHERE m.tenant_id=organizations.id AND m.user_id=core.current_user_id() AND m.status='active')
);
CREATE POLICY organizations_update_admin ON core.organizations FOR UPDATE
 USING(core.has_org_permission(id,'organization.manage'))
 WITH CHECK(core.has_org_permission(id,'organization.manage'));
CREATE POLICY memberships_read_member ON core.memberships FOR SELECT USING(
 user_id=core.current_user_id() OR core.has_org_permission(tenant_id,'members.read')
);
CREATE POLICY memberships_manage ON core.memberships FOR ALL
 USING(core.has_org_permission(tenant_id,'members.manage'))
 WITH CHECK(core.has_org_permission(tenant_id,'members.manage'));
CREATE POLICY roles_read_org ON core.roles FOR SELECT USING(tenant_id=core.current_tenant_id() AND core.has_org_permission(tenant_id,'organization.read'));
CREATE POLICY roles_manage_org ON core.roles FOR ALL USING(core.has_org_permission(tenant_id,'roles.manage')) WITH CHECK(core.has_org_permission(tenant_id,'roles.manage'));
CREATE POLICY role_permissions_read_org ON core.role_permissions FOR SELECT USING(tenant_id=core.current_tenant_id() AND core.has_org_permission(tenant_id,'organization.read'));
CREATE POLICY role_permissions_manage_org ON core.role_permissions FOR ALL USING(core.has_org_permission(tenant_id,'roles.manage')) WITH CHECK(core.has_org_permission(tenant_id,'roles.manage'));
CREATE POLICY membership_roles_read_org ON core.membership_roles FOR SELECT USING(tenant_id=core.current_tenant_id() AND core.has_org_permission(tenant_id,'members.read'));
CREATE POLICY membership_roles_manage_org ON core.membership_roles FOR ALL USING(core.has_org_permission(tenant_id,'roles.manage')) WITH CHECK(core.has_org_permission(tenant_id,'roles.manage'));
CREATE POLICY installations_read_org ON core.product_installations FOR SELECT USING(tenant_id=core.current_tenant_id() AND core.has_org_permission(tenant_id,'organization.read'));
CREATE POLICY installations_manage_org ON core.product_installations FOR ALL USING(core.has_org_permission(tenant_id,'products.manage')) WITH CHECK(core.has_org_permission(tenant_id,'products.manage'));
CREATE POLICY sharing_read_org ON core.sharing_grants FOR SELECT USING(tenant_id=core.current_tenant_id() AND core.has_org_permission(tenant_id,'sharing.read'));
CREATE POLICY sharing_manage_org ON core.sharing_grants FOR ALL USING(core.has_org_permission(tenant_id,'sharing.manage')) WITH CHECK(core.has_org_permission(tenant_id,'sharing.manage'));
CREATE POLICY audit_read_org ON core.audit_logs FOR SELECT USING(tenant_id=core.current_tenant_id() AND core.has_org_permission(tenant_id,'audit.read'));
CREATE POLICY audit_insert_context ON core.audit_logs FOR INSERT WITH CHECK(tenant_id=core.current_tenant_id() AND (actor_user_id=core.current_user_id() OR actor_service IS NOT NULL));

REVOKE ALL ON FUNCTION core.resolve_external_user(text,text,text,text) FROM PUBLIC;
REVOKE ALL ON FUNCTION core.create_organization(text,text) FROM PUBLIC;
REVOKE ALL ON FUNCTION core.has_org_permission(uuid,text) FROM PUBLIC;
COMMIT;
