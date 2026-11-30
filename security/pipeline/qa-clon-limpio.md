# QA de reproducibilidad: clon limpio siguiendo solo el README

## Revisión (30-nov-2026)

- **Commit probado:** `e089552` (`main`)
- **Entorno:** macOS (Apple Silicon), JDK 25, Docker Desktop
- **Método:** `git clone` en una carpeta nueva y ejecución literal de los comandos del README, sin usar nada del repositorio de trabajo.

| Sección del README | Comando | Resultado | Hallazgo |
|---|---|---|---|
| 3.2 | `./mvnw -DskipTests compile` | ❌ `zsh: permission denied: ./mvnw` | QA-1 |
| 3.2 | `sh ./mvnw -DskipTests compile` | ✅ BUILD SUCCESS | — |
| 3.2 | `sh ./mvnw spring-boot:run` | ✅ WebGoat y WebWolf abren en `127.0.0.1` | — |
| 3.3 | `docker build -t webgoat-ssdlc .` | ❌ `COPY target/webgoat-*.jar`: no existe el JAR | QA-2 |
| 3.3 (corregida) | `sh ./mvnw -DskipTests package` + `docker compose -f infra/docker-compose.yml up -d --build` | ✅ `webgoat` **healthy**; `/WebGoat/login` y `/WebWolf/login` → 200 | — |
| 4 (CI) | PR hacia `main` | ✅ Los 7 jobs en verde (PR #27) | — |

### Hallazgos y corrección

| ID | Problema | Corrección en el README |
|---|---|---|
| QA-1 | `mvnw` está versionado sin permiso de ejecución: `./mvnw` falla en Linux y macOS | Todos los comandos usan `sh ./mvnw` (como hace el pipeline) |
| QA-2 | La sección 3.3 solo hacía `compile` (no genera el JAR) y usaba el Dockerfile original | `package` + compose endurecido de `infra/` (Fase 5) |
| QA-3 | La sección 4 mostraba 4 jobs "en integración" y no explicaba cómo correr ZAP en local | Tabla de los 7 jobs con su criterio de bloqueo + subsección 4.1 (DAST en local) |

Evidencia: `capturas/qa-01-clon-limpio-webgoat-arriba.png` y `capturas/qa-02-clon-limpio-compose-healthy.png`.
