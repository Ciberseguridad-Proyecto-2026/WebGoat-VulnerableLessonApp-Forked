# Fase 5: IaC y endurecimiento del contenedor

**Responsable:** Christian Sosa
**Fecha de los escaneos:** 29-nov-2026
**Archivos endurecidos:** [`infra/Dockerfile`](../../infra/Dockerfile), [`infra/docker-compose.yml`](../../infra/docker-compose.yml), [`infra/healthcheck/HealthCheck.java`](../../infra/healthcheck/HealthCheck.java)
**Job del pipeline:** `iac` en [`.github/workflows/devsecops.yml`](../../.github/workflows/devsecops.yml)

## 1. Qué se compara

| | Antes | Después |
|---|---|---|
| Dockerfile | [`Dockerfile`](../../Dockerfile) original de WebGoat (raíz del repo, se conserva sin cambios) | [`infra/Dockerfile`](../../infra/Dockerfile) |
| Despliegue | `docker run -p 127.0.0.1:8080:8080 -p 127.0.0.1:9090:9090 webgoat/webgoat` del README de WebGoat, transcrito a compose en [`antes/docker-compose.yml`](antes/docker-compose.yml) solo para poder escanearlo | [`infra/docker-compose.yml`](../../infra/docker-compose.yml) |
| Imagen | `webgoat:original` (construida con el Dockerfile original y el mismo JAR) | `webgoat:hardened` (misma versión del JAR) |

Reportes crudos: [`antes/`](antes/) y [`despues/`](despues/) (`trivy-image.json`, `trivy-image.txt`, `trivy-config.json`, `checkov.json`, `kics.json`).

## 2. Herramientas y versiones

| Herramienta | Versión | Qué analiza | Umbral de bloqueo en el job `iac` |
|---|---|---|---|
| Trivy config | 0.76.2 (binario con checksum SHA-256) | Dockerfile y compose de `infra/` | Misconfiguración HIGH o CRITICAL |
| Checkov | 3.4.11 (`pipx`, versión fija) | Dockerfile | Cualquier check fallido |
| KICS | 2.1.20 (imagen fijada por digest) | Dockerfile **y docker-compose** | MEDIUM o superior |
| Trivy image | 0.76.2 | Imagen del job `build` (SO, librerías y secretos) | Vulnerabilidad del SO HIGH/CRITICAL **con parche**, o cualquier secreto |

Se usan tres analizadores de IaC porque se complementan: Trivy y Checkov no evalúan `docker-compose.yml`, y KICS sí (capacidades, `security_opt`, healthcheck). Las vulnerabilidades de librerías Java de la imagen se reportan en `trivy-image.json`, pero su gate es el job `sca` (Grype con VEX). Así no se bloquea dos veces por el mismo XStream de la lección.

## 3. Resultados antes y después

| Métrica | Antes | Después | Cambio |
|---|---:|---:|---|
| **KICS** (Dockerfile + compose) | 3 MEDIUM, 1 LOW | 0 MEDIUM, 0 LOW, 1 INFO | −4 hallazgos accionables |
| **Trivy image: CVEs del SO** | **242** (229 MEDIUM, 13 LOW; 138 con parche) | **4** (4 MEDIUM) | **−98 %** |
| Trivy image: CVEs de librerías Java | 1 C, 22 H, 14 M | 1 C, 22 H, 14 M | Igual (las controla `sca`; ver §5) |
| Trivy image: secretos en capas | 0 | 0 | — |
| Trivy config | 0 fallos | 0 fallos | — |
| Checkov | 31 ok, 0 fallidos | 48 ok, 0 fallidos | +17 checks aplicables (multi-stage, HEALTHCHECK, USER) |
| Estado del healthcheck | **`unhealthy`** siempre | `healthy` a los 30 s | Corregido (ver §4) |
| Tamaño de la imagen (contenido) | 307 MB | 273 MB | −11 % |
| Pruebas de integración REST contra el contenedor | — | **47/47 OK** | [`despues/pruebas-integracion.txt`](despues/pruebas-integracion.txt) |

Hallazgos KICS del **antes** (todos en el despliegue):

| Severidad | Hallazgo KICS | Corrección en `infra/` |
|---|---|---|
| MEDIUM | Container Capabilities Unrestricted | `cap_drop: [ALL]` |
| MEDIUM | Security Opt Not Set | `security_opt: [no-new-privileges:true]` |
| MEDIUM | Healthcheck Not Set | `healthcheck:` en el compose y `HEALTHCHECK` en la imagen |
| LOW | Chown Flag Exists (`COPY --chown`) | El JAR queda de root con `--chmod=0444`: el proceso no puede modificarlo |

Hallazgo que queda en el **después**:

- *INFO: Shared Volumes Between Containers.* KICS lo marca por el volumen con nombre `webgoat-data`. Solo lo monta este servicio y es necesario para que la base HSQLDB y el progreso sobrevivan a un reinicio con el sistema de archivos en solo lectura. Se acepta.

Las 4 CVEs MEDIUM del SO (`libexpat` CVE-2026-124317, CVE-2026-128241 y CVE-2026-134703; `zlib` CVE-2026-4738) ya tienen parche en Alpine (`libexpat 2.11.0-r0`, `zlib 1.4-r0`). No se aplica `apk upgrade` para que el build sea reproducible. Dependabot (ecosistema `docker`, directorio `/infra`) propone el nuevo digest de `eclipse-temurin:25-jdk-alpine` cuando incluya esos paquetes. Están por debajo del umbral del gate (HIGH/CRITICAL).

## 4. Controles aplicados

### `infra/Dockerfile`

| Control | Antes | Después | Por qué |
|---|---|---|---|
| Imagen base | `eclipse-temurin:25-jdk-noble` (etiqueta móvil, Ubuntu completo) | `eclipse-temurin:25-jdk-alpine@sha256:22edbb10…` | Digest inmutable (cadena de suministro) y base mínima: 242 → 4 CVEs de SO |
| Usuario | `webgoat` por nombre, con `/bin/bash` | UID/GID numérico `10001`, shell `/sbin/nologin` | `runAsNonRoot` de Kubernetes solo se puede verificar con UID numérico |
| Herramientas | `apt`, `curl` ausente, utilidades de Ubuntu | Sin `apk`, sin `wget`, sin `nc`, sin `binutils` ni `openssl` CLI | Menos herramientas para un atacante que logre ejecutar comandos (lección *Command Injection*) |
| Bits setuid/setgid | Los de la base | Eliminados (`chmod a-s`) | Evita escaladas locales |
| Propiedad del JAR | `webgoat` (escribible por el proceso) | `root`, modo `0444` | El proceso no puede sustituir su propio código |
| HEALTHCHECK | `curl --fail …`, pero **curl no existe en la imagen**, así que el contenedor estaba siempre `unhealthy` | Clase Java compilada en una etapa aparte (`HealthCheck.java`) que consulta `/WebGoat/actuator/health` | Sin herramientas de descarga en la imagen final |
| ENTRYPOINT | `--add-opens` duplicados | Sin duplicados; `MaxRAMPercentage=75`, `ExitOnOutOfMemoryError` | La JVM respeta el límite de memoria del contenedor |
| Contexto de build | `.dockerignore` de la raíz | `infra/Dockerfile.dockerignore`: solo entran el JAR y el healthcheck | No se copian fuentes, `.git` ni secretos al contexto |

**Por qué se mantiene el JDK** (y no un JRE o una imagen *distroless*): la lección *SQL Injection → Mitigation (10b)* compila código Java en tiempo de ejecución con `javax.tools.ToolProvider`, que solo existe en el JDK.
**Por qué se mantiene `/bin/sh`** (busybox): la lección *Command Injection* ejecuta `/bin/sh -c` con `ping`, `cat` y `whoami`. Quitarlo rompería el ejercicio, y `AGENTS.md` prohíbe tocar las vulnerabilidades de las lecciones.

### `infra/docker-compose.yml`

| Control | Valor |
|---|---|
| Puertos | `127.0.0.1:8080` (WebGoat) y `127.0.0.1:9090` (WebWolf): nunca en `0.0.0.0` del host |
| Sistema de archivos | `read_only: true`. Solo son escribibles el volumen `webgoat-data` (HSQLDB y progreso), `/tmp` y el directorio de trabajo (tmpfs con `noexec,nosuid,nodev`) |
| Privilegios | `user: 10001:10001`, `cap_drop: [ALL]`, `no-new-privileges:true` |
| Recursos | 2 CPU, 2 GB de RAM, 512 procesos, `nofile` 4096/8192 |
| Salud y reinicio | `healthcheck` sin curl, `restart: unless-stopped` |
| Logs | `json-file` rotado (3 × 10 MB) |
| Zona horaria | `TZ` configurable (por defecto UTC). Debe coincidir con la del equipo del estudiante, porque la lección *Insecure Deserialization* compara la hora del token con la del servidor |

### Problemas encontrados al endurecer (y cómo se resolvieron)

1. **SQL Injection 10b fallaba con `read_only`.** `javax.tools` escribe `TestClass.class` en el directorio de trabajo. Se resolvió en la infraestructura, sin tocar la lección: `WORKDIR /home/webgoat/work` montado como tmpfs y el JAR invocado por ruta absoluta.
2. **Insecure Deserialization fallaba también con la imagen original.** El contenedor usaba `TZ=Europe/Amsterdam` y el cliente UTC, así que el token parecía de otra hora. Se resolvió con `TZ` configurable en el compose.
3. **Healthcheck siempre en rojo en el original** (curl no instalado): resuelto con `HealthCheck.java`.

Con esos tres ajustes, la suite REST completa (`src/it`, 47 pruebas) pasa contra el contenedor endurecido.

## 5. Qué no corrige este endurecimiento (excepciones)

- **XStream 1.4.5 y el resto de librerías vulnerables de las lecciones** siguen dentro del JAR: son el objetivo de formación. Se gestionan en el job `sca` con VEX y excepciones acotadas. Ver [`../remediacion.md`](../remediacion.md#3-excepciones).
- **El `Dockerfile` de la raíz** se conserva sin cambios porque lo usa el proceso de release de WebGoat (`CREATE_RELEASE.md`). El pipeline del proyecto construye y escanea `infra/Dockerfile`.
- **Actuator `env` y `configprops`** siguen expuestos en `application-webgoat.properties`. Es configuración de la aplicación, no de la infraestructura; queda en la remediación de Pablo Siquinajay.

## 6. Cómo reproducir los escaneos

```bash
# Desde la raíz del repositorio, con Docker en marcha
./mvnw -B -DskipTests package
docker build -f Dockerfile       -t webgoat:original .
docker build -f infra/Dockerfile -t webgoat:hardened .

# IaC
trivy config infra
checkov -d infra --framework dockerfile --skip-download
docker run --rm -v "$PWD/infra:/path:ro" checkmarx/kics:v2.1.20 scan -p /path --disable-secrets

# Imagen (antes / después)
trivy image --scanners vuln,secret webgoat:original
trivy image --scanners vuln,secret webgoat:hardened

# Despliegue endurecido y pruebas REST contra él
docker compose -f infra/docker-compose.yml up -d --build
./mvnw -P '!start-server,local-server' -Dtest=none -Dsurefire.failIfNoSpecifiedTests=false \
  -Dit.test='org.owasp.webgoat.integration.*IntegrationTest' verify
```

En Windows (PowerShell) se usa `.\mvnw.cmd` y `${PWD}` en lugar de `$PWD`.
