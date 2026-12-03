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

### Instalar la CA de confianza

La extensión exige `sslmode=verify-full`. Obtén del administrador la CA **pública** que firma el certificado del destino. Si conectas directamente, el destino es PostgreSQL. Si conectas por PgBouncer, es el pooler. El valor de `host` debe figurar en el SAN del certificado que presenta ese destino. Para una dirección IP, el certificado necesita un SAN de tipo IP.

Ejecuta estos comandos como el usuario que inicia SRCDS. En Docker, ejecútalos dentro del contenedor con el directorio personal en un volumen persistente. El ejemplo instala una CA en un perfil nuevo. Si ya existe `root.crt`, incorpora la CA al conjunto de confianza existente para conservar las demás conexiones.

```sh
install -d -m 0700 "$HOME/.postgresql"
install -m 0600 /ruta/ca-publica.crt "$HOME/.postgresql/root.crt"
```

También puedes montar el archivo público en modo de solo lectura y definir `PGSSLROOTCERT=/ruta/montada/ca.crt` en el entorno de SRCDS antes de iniciarlo. El usuario del proceso necesita permiso de lectura. La clave privada de la CA permanece con su emisor y la clave privada del servidor permanece en el servicio que termina TLS.

Añade una entrada dentro de `"Databases"` en `addons/sourcemod/configs/databases.cfg`. Sustituye el host, el puerto, la base y las credenciales por los de tu instalación.

```text
"pgsql_guard"
{
    "driver"    "pgsql"
    "host"      "db.example.org"
    "port"      "5432"
    "database"  "guard"
    "user"      "guard_writer"
    "pass"      "<contraseña del rol>"
}
```

En PostgreSQL, habilita TLS con el certificado del servidor y su clave. Configura una regla `hostssl` con `scram-sha-256` para la base, el rol y la red cliente, antes de cualquier regla más amplia que también coincida. El rol necesita un verificador SCRAM. Selecciona la entrada `pgsql_guard` en el plugin consumidor y comprueba que puede ejecutar una consulta.

### Conexión por PgBouncer

En la entrada de SourceMod, usa el nombre certificado de PgBouncer y su puerto de escucha. Para exigir TLS al cliente y verificar PostgreSQL desde el pooler, configura estas opciones en `pgbouncer.ini`. Las rutas corresponden al sistema de archivos que ve PgBouncer.

```ini
[pgbouncer]
auth_type = scram-sha-256
client_tls_sslmode = require
client_tls_cert_file = /etc/pgbouncer/tls/pooler.crt
client_tls_key_file = /etc/pgbouncer/tls/pooler.key
server_tls_sslmode = verify-full
server_tls_ca_file = /etc/pgbouncer/tls/postgres-ca.crt
```

En `[databases]`, especifica el host cuyo nombre figura en el certificado de PostgreSQL. Para reproducir la prueba con `auth_file`, usa el mismo rol en ambos tramos y copia su verificador SCRAM exacto desde PostgreSQL al archivo de usuarios protegido de PgBouncer. Generar otro verificador con la misma contraseña produce una sal distinta.

## Compatibilidad comprobada

| Servidor | Ruta desde SRCDS Linux x86 | Resultado |
|---|---|---|
| PostgreSQL 15.17 | Directa | Guard SQL inicializó su tabla con SCRAM y TLS 1.3. La conexión falló al faltar la CA y al usar un nombre ajeno al certificado. |
| PostgreSQL 18.7 | Directa | La consulta confirmó SCRAM-SHA-256 y TLS 1.3. |
| PostgreSQL 18.7 | PgBouncer 1.24.1 en modo `transaction` | La consulta llegó con el rol esperado. El pooler registró TLS 1.3 en ambos tramos, con autenticación SCRAM. |

El plugin de prueba en `tests/guard_sql_probe.sp` escribe una fila sintética mediante DBI en la tabla creada por Guard y revierte la transacción. Para repetirlo, compílalo con `spcomp` y los includes oficiales, cárgalo en el servidor de prueba y ejecuta `sm_pg_guard_probe_write` desde su consola con una entrada `pgsql_probe`. Verifica en PostgreSQL que la tabla conserva su recuento inicial. El ZIP distribuye únicamente la extensión y sus documentos.

El procedimiento completo está en `docs/dev/verification.md` del repositorio.
