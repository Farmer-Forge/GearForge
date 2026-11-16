-- Bootstrap: the schemas must exist before the stack can start, because
-- PostgREST refuses to run when a schema in [api] schemas is missing.
-- forge is the model (exposed through the API); forge_private holds helpers
-- and is deliberately NOT in [api] schemas. What goes in them is added by later tasks.
create schema if not exists forge;
create schema if not exists forge_private;
