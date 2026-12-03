# SourceMod DBI PostgreSQL

Driver PostgreSQL para SRCDS Linux x86 de L4D2. Usa las fuentes de la extensión de AlliedModders correspondientes a SourceMod 1.12.0.7230 (`fa56d4253`), con libpq 15.20 integrada y las bibliotecas OpenSSL 3 de 32 bits del contenedor. Sirve a los plugins que seleccionan el driver `pgsql` en SourceMod.

## Compilación

En un host Linux x86-64 con Docker, Git, Bash, make, curl y Python 3, ejecuta:

```sh
make release-linux
```

El ZIP instalable queda en `dist/sourcemod-dbi-postgresql-linux-x86.zip`. Los SHA de las fuentes, el checksum del tarball PostgreSQL y la imagen base del compilador están en `scripts/deps/linux.sh` y `scripts/build/Dockerfile`. Las dependencias del sistema del compilador proceden de los repositorios Debian de la imagen. El binario carga `libssl.so.3`, `libcrypto.so.3` y el runtime C/C++ i386 del gameserver.

## Uso

Instala `addons/sourcemod/extensions/dbi.pgsql.ext.so` antes de iniciar el proceso SRCDS. Conserva la extensión anterior para poder restaurarla. En un stack administrado, integra el reemplazo después de instalar el paquete oficial de SourceMod. Cada actualización de la revisión de SourceMod requiere validar el binario correspondiente.

La extensión exige `sslmode=verify-full` en cada conexión. El campo `host` de `databases.cfg` debe coincidir con el nombre o IP del certificado del servidor. Instala la CA de confianza en `~/.postgresql/root.crt` del usuario de SRCDS o configura `PGSSLROOTCERT` al iniciar el proceso. PostgreSQL selecciona SCRAM mediante una regla `hostssl` con `scram-sha-256` y un rol con verificador SCRAM. El parche usa parámetros de conexión independientes para el host, la base y las credenciales.

## Prueba en DEV

El 3 de diciembre de 2026 se probó la extensión en un SRCDS temporal en Valpo2 con los binarios de Competitive DEV y SourceMod 1.12.0.7230, contra PostgreSQL 15.17 en un contenedor temporal de Valpo1. Guard SQL 1.0.0 inicializó su tabla. PostgreSQL confirmó SCRAM para el rol y TLS 1.3 con `TLS_AES_256_GCM_SHA384`. Se comprobaron dos rechazos de conexión, al faltar la CA y al usar un nombre ajeno al certificado.

El plugin de prueba en `tests/guard_sql_probe.sp` escribe una fila sintética mediante DBI en la tabla creada por Guard y revierte la transacción. Para repetirlo, compílalo con `spcomp` y los includes oficiales, cárgalo en el servidor de prueba y ejecuta `sm_pg_guard_probe_write` desde su consola con una entrada `pgsql_probe`. Verifica en PostgreSQL que la tabla conserva su recuento inicial. El ZIP distribuye únicamente la extensión y sus documentos.

El procedimiento completo está en `docs/dev/verification.md` del repositorio.
