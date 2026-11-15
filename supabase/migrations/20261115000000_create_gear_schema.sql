-- Bootstrap: GearForge's own schema must exist before the stack can start,
-- because PostgREST refuses to run when a schema in [api] schemas is missing.
-- gear holds everything app-specific (spec section 6); GearForge creates
-- nothing in public (ADR 0003). What goes in it is added by later tasks.
create schema if not exists gear;
grant usage on schema gear to authenticated, service_role;
