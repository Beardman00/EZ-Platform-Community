ALTER ROLE ez_app IN DATABASE ez_data SET search_path = app, public;
ALTER ROLE ez_migratie IN DATABASE ez_data SET search_path = app, public;
REVOKE CONNECT ON DATABASE postgres, template1, ez_data FROM PUBLIC;
GRANT CONNECT ON DATABASE ez_data TO ez_migratie, ez_app;
SELECT has_database_privilege('ez_app','ez_data','CONNECT') AS moet_waar,
       has_database_privilege('ez_app','postgres','CONNECT') AS moet_onwaar;
