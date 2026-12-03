# Verificar una instalación de prueba

En un servidor DEV aislado, instala la extensión x86 y el satélite L4D2 Guard SQL. Usa una base temporal, un rol dedicado con permiso para crear su tabla y una entrada SourceMod denominada `pgsql_probe`. Configura `l4d2_guard_database pgsql_probe` y recarga el satélite después de ejecutar las configuraciones. El servidor debe procesar frames para completar los callbacks asíncronos.

Antes de instalar la CA, comprueba que la conexión indica que falta el certificado raíz. Instala la CA y recarga el satélite. Verifica en PostgreSQL con una cuenta administrativa:

```sql
SELECT type, database, user_name, address, auth_method
FROM pg_hba_file_rules
ORDER BY line_number;

SELECT rolname, rolpassword LIKE 'SCRAM-SHA-256$%' AS scram_verifier
FROM pg_authid WHERE rolname = 'guard_probe';

SELECT a.usename, a.client_addr, s.ssl, s.version, s.cipher
FROM pg_stat_activity AS a
JOIN pg_stat_ssl AS s USING (pid)
WHERE a.usename = 'guard_probe';

SELECT count(*) FROM guard_detections;
```

La regla aplicable debe ser `hostssl` con `scram-sha-256`. Se espera `scram_verifier=true`, `ssl=true` y una conexión desde el gameserver. Guard SQL crea la tabla en su inicialización.

Compila `tests/guard_sql_probe.sp` con el compilador SourcePawn y carga su SMX en el SRCDS de prueba. Ejecuta `sm_pg_guard_probe_write` y comprueba el mensaje `inserted one row and rolled back`. Repite el recuento para confirmar que la prueba no dejó detecciones sintéticas. Para validar el nombre del servidor, apunta la misma entrada a un alias que resuelva al mismo host y que esté ausente del certificado, recarga las entradas con `sm_reload_databases` y repite la prueba. Debe fallar con un error de identidad del servidor.
