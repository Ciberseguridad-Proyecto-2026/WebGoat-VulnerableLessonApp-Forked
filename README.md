# Desarrollo seguro de una aplicación sobre OWASP WebGoat (SSDLC)

[![Java 25](https://img.shields.io/badge/Java-25-green.svg)](https://jdk.java.net/25/)
[![Spring Boot](https://img.shields.io/badge/Spring%20Boot-4.x-6DB33F.svg)](https://spring.io/projects/spring-boot)
[![License: GPL-2.0](https://img.shields.io/badge/License-GPL--2.0-blue.svg)](LICENSE.txt)

Proyecto final del curso **Desarrollo Seguro de una Aplicación**: un fork académico de
[OWASP WebGoat](https://github.com/WebGoat/WebGoat) llevado por las fases 0 a 8 del ciclo de
desarrollo seguro (SSDLC): diagnóstico de madurez, diseño, modelo de amenazas, SAST, SCA/SBOM,
IaC, DAST, guardrails, remediación y plan de pentest.

> **Advertencia.** WebGoat es una aplicación **intencionalmente vulnerable** para formación. No debe
> exponerse fuera de `127.0.0.1` ni usarse con datos reales. Las vulnerabilidades de las lecciones
> **no se corrigen** (son el objetivo didáctico); el proyecto protege el contenedor, la
> autenticación de la plataforma, la cadena de suministro y el pipeline. Todas las pruebas se
> ejecutan **solo contra la instancia propia del equipo**.

## 1. Equipo y responsabilidades

| Integrante | Rol en la entrega final | Fases y rutas |
|---|---|---|
| **Pablo Siquinajay** | Diseño, modelo de amenazas, plan de pentest y documento maestro | Fases 1, 2 y 8; `security/diseño/`, `security/threat-model/`, `security/pentest-plan.md`, `README.md`, `security/informe/` |
| **Ana Lopez** | Pipeline, DAST y guardrails | Fases 3, 6 y 7; `.github/workflows/devsecops.yml`, `.semgrep/`, `.zap/`, `security/dast/`, política de bloqueo |
| **Christian Sosa** | Dependencias, IaC, gestión de hallazgos y madurez final | Fases 4, 5, 7 y 8; `infra/`, `security/iac/`, `security/sbom/`, `security/vex/`, `security/defectdojo/`, remediación y madurez final |

## 2. Índice de entregables

### Fase 0 y 1 — Madurez inicial y diseño

| Entregable | Enlace |
|---|---|
| Diagnóstico de madurez SAMM (antes) | [`security/madurez-inicial.md`](security/madurez-inicial.md) |
| Arquitectura de componentes y despliegue | [`security/diseño/arquitectura.md`](security/diseño/arquitectura.md) |
| DFD con límites de confianza | [`security/diseño/dfd.md`](security/diseño/dfd.md) |
| Clasificación de datos | [`security/diseño/clasificacion-datos.md`](security/diseño/clasificacion-datos.md) |
| 24 requisitos OWASP ASVS 4.0.3 | [`security/diseño/requisitos-asvs.md`](security/diseño/requisitos-asvs.md) |

### Fase 2 — Modelo de amenazas

| Entregable | Enlace |
|---|---|
| Modelo editable en OWASP Threat Dragon (JSON v2) | [`security/threat-model/webgoat-threat-model.json`](security/threat-model/webgoat-threat-model.json) |
| Catálogo de 16 amenazas STRIDE y matriz de trazabilidad | [`security/threat-model/amenazas.md`](security/threat-model/amenazas.md) |

### Fase 3 y 4 — SAST, SCA y SBOM

| Entregable | Enlace |
|---|---|
| Reglas SAST propias de Semgrep | [`.semgrep/reglas-sast.yml`](.semgrep/reglas-sast.yml) |
| Análisis de los 5 hallazgos SAST principales | [`security/sast-analisis.md`](security/sast-analisis.md) |
| SBOM CycloneDX, reporte Grype y árbol de dependencias | [`security/sbom/`](security/sbom/) |
| Priorización CVSS, EPSS, KEV y alcanzabilidad | [`security/sca-priorizacion.md`](security/sca-priorizacion.md) |
| Declaraciones VEX | [`security/vex/`](security/vex/) |
| Publicación en Dependency-Track | [`security/dtrack/README.md`](security/dtrack/README.md) |

### Fase 8 — Plan de pentest y madurez final

| Entregable | Enlace |
|---|---|
| Plan de pentest OWASP WSTG (planificado, no ejecutado) | [`security/pentest-plan.md`](security/pentest-plan.md) |
| Madurez final (antes/después) | `security/madurez-final.md` — pendiente, Christian Sosa |
| Documento técnico PDF | `security/informe/informe-tecnico.pdf` — pendiente de ensamblado |

### Entregables pendientes para el congelamiento

Los siguientes artefactos se están cerrando en paralelo y se enlazarán aquí al mergear sus PR:
`infra/` (Dockerfile y compose endurecidos), `security/iac/`, `.zap/`, `security/dast/`,
`security/politica-de-bloqueo.md`, `security/defectdojo/`, `security/remediacion.md` y
`security/madurez-final.md`.

## 3. Cómo ejecutar todo en local

### 3.1 Requisitos

- **Java 25** (el build fija source/target 25).
- **Maven Wrapper** incluido (`mvnw` / `mvnw.cmd`); no hace falta instalar Maven.
- **Docker** (opcional, solo para construir y ejecutar la imagen).
- Navegador moderno para la UI.

### 3.2 Compilar y ejecutar con Spring Boot

```bash
# Linux / macOS
sh ./mvnw -DskipTests compile
sh ./mvnw spring-boot:run

# Windows PowerShell
.\mvnw.cmd -DskipTests compile
.\mvnw.cmd spring-boot:run
```

Abrir:

- WebGoat: <http://127.0.0.1:8080/WebGoat>
- WebWolf: <http://127.0.0.1:9090/WebWolf>

La aplicación se enlaza por defecto a `127.0.0.1`. Para limpiar datos de ejecuciones anteriores:

```bash
sh ./mvnw clean -Pcleanall
```

### 3.3 Construir y ejecutar el contenedor endurecido

La imagen se construye con el Dockerfile endurecido de la Fase 5 (`infra/Dockerfile`), que **copia el JAR ya compilado**. Por eso primero hay que generar el JAR con `package` (`compile` no lo genera):

```bash
sh ./mvnw -DskipTests package
docker compose -f infra/docker-compose.yml up -d --build
docker compose -f infra/docker-compose.yml ps      # esperar a que diga (healthy)
```

El compose ejecuta el contenedor con usuario no root, sistema de archivos de solo lectura, `cap_drop: [ALL]`, `no-new-privileges`, límites de recursos y puertos **solo en loopback** (`127.0.0.1:8080` y `127.0.0.1:9090`). Para detenerlo: `docker compose -f infra/docker-compose.yml down`.

No publicar los puertos sin la dirección (`-p 8080:8080`): WebGoat es intencionalmente vulnerable.

### 3.4 Pruebas y calidad

```bash
# Pruebas unitarias y de componente Spring
sh ./mvnw test

# Una clase concreta
sh ./mvnw -Dtest=ActuatorExposureTaskTest test

# Pruebas unitarias + integración REST + Playwright (perfil start-server)
sh ./mvnw verify

# Formato y análisis estático del propio proyecto
sh ./mvnw spotless:check
sh ./mvnw checkstyle:check
```

En Linux y macOS se invoca con `sh ./mvnw` porque el wrapper está versionado sin permiso de ejecución. En Windows, sustituir `sh ./mvnw` por `.\mvnw.cmd`.

## 4. Cómo ejecutar el pipeline en CI

El workflow [`.github/workflows/devsecops.yml`](.github/workflows/devsecops.yml) se ejecuta en cada
**pull request hacia `main`** y manualmente con `workflow_dispatch`. Usa `permissions: contents: read`
y fija las acciones de terceros por SHA.

| Orden | Job | Herramienta | Bloquea si… | Estado |
|---|---|---|---|---|
| 1 | `secretos` | Gitleaks | Hay un secreto en los commits del PR | ✅ Activo |
| 2 | `sast` | Semgrep + reglas propias (SARIF) | El PR introduce hallazgos ERROR (diff-aware) | ✅ Activo |
| 3 | `sca` | Syft + Grype (VEX) + Trivy licencias | Critical no aceptado o licencia prohibida | ✅ Activo |
| 4 | `build` | Maven + Docker (`infra/Dockerfile`) | No compila o no construye la imagen | ✅ Activo |
| 5 | `iac` | Trivy config, Checkov, KICS, Trivy image | Misconfiguración o CVE por encima del umbral | ✅ Activo |
| 6 | `dast` | ZAP baseline + `.zap/rules.tsv` | Aparece una regla marcada FAIL | ✅ Activo |
| 7 | `publicacion` | Artefactos, Dependency-Track, DefectDojo | No bloquea (publica reportes) | ✅ Activo |

`build` espera a `secretos`, `sast` y `sca`; `iac` y `dast` reutilizan la imagen del artefacto `webgoat-image`. Umbrales, justificación y proceso de excepción: [`security/politica-de-bloqueo.md`](security/politica-de-bloqueo.md).

Los reportes de cada etapa se publican como **artefactos** del workflow. La publicación en
Dependency-Track y DefectDojo solo se ejecuta si existen los secretos `DTRACK_URL`,
`DTRACK_API_KEY`, `DEFECTDOJO_URL` y `DEFECTDOJO_TOKEN`; **ningún valor se versiona**. Las
instancias locales equivalentes se documentan en `security/dtrack/README.md` y, cuando esté
disponible, en `security/defectdojo/`.

> **Regla de gates:** ninguna etapa de seguridad usa `|| true` ni `continue-on-error`. Un gate
> falla cuando se supera su umbral y su justificación queda en la política de bloqueo.

### 4.1 Ejecutar DAST (ZAP) en local

Solo contra la **instancia propia**. Con el contenedor levantado (sección 3.3), en la misma red de Docker:

```bash
docker network create zapnet
docker network connect --alias webgoat zapnet webgoat

# Baseline (igual que el job dast del pipeline)
docker run --rm --network zapnet \
  -v "$(pwd)/.zap:/zap/wrk/.zap:ro" -v "$(pwd)/security/dast:/zap/wrk:rw" \
  ghcr.io/zaproxy/zaproxy:stable \
  zap-baseline.py -t http://webgoat:8080/WebGoat/login -c .zap/rules.tsv -I -r baseline.html -J baseline.json

# Escaneo autenticado (Automation Framework). Registrar antes un usuario de prueba
# y exportar ZAP_USER y ZAP_PASS; en Apple Silicon agregar --platform linux/amd64.
docker run --rm --network zapnet --shm-size=2g -e ZAP_USER -e ZAP_PASS \
  -v "$(pwd)/.zap:/zap/wrk/.zap:ro" -v "$(pwd)/security/dast:/zap/wrk:rw" \
  ghcr.io/zaproxy/zaproxy:stable zap.sh -cmd -autorun /zap/wrk/.zap/plan.yaml
```

Resultados, top 5 y limitaciones: [`security/dast/dast-analisis.md`](security/dast/dast-analisis.md).

## 5. Remediación y excepciones

- Se corrigen al menos **5 hallazgos** mediante pull requests con evidencia antes/después; cada
  integrante aporta dos. El registro consolidado estará en `security/remediacion.md` (Christian Sosa).
- Correcciones de Pablo Siquinajay (configuración de plataforma, no lecciones):
  1. **Actuator:** exponer solo `health` y ocultar detalles; `env` y `configprops` dejaban de ser
     públicos (ASVS V14.5.1 / V4.1.1). Rama `fix/actuator-exposicion`.
  2. **Stack traces:** `spring.web.error.include-stacktrace=never` en WebGoat y WebWolf; en
     WebWolf además se corrige la clave obsoleta de Spring Boot 3 (ASVS V7.4.1). Rama
     `fix/stacktrace-config`.
- **Excepciones aceptadas:** las vulnerabilidades intencionales de las lecciones (SQLi, XSS, IDOR,
     criptografía, deserialización) y la exfiltración didáctica de WebWolf se documentan con VEX en
     `security/vex/` y en [`security/threat-model/amenazas.md`](security/threat-model/amenazas.md) §8.
     No se corrigen porque romperían la aplicación de formación.

## 6. Declaración de uso de IA

El equipo utilizó un asistente de IA como apoyo para **redactar borradores** de documentación,
generar el JSON del modelo de amenazas a partir del DFD y proponer cambios de configuración.
Declaración completa:

- Todo el contenido fue **revisado, corregido y validado** por los integrantes antes de integrarse.
- Los cambios de código y configuración se verificaron con el build y las pruebas del repositorio
  (`.\mvnw test`, pruebas de la lección y validación del JSON contra el esquema oficial de Threat Dragon).
- No se compartieron secretos, credenciales ni datos personales con el asistente.
- El equipo puede **explicar y defender** cada artefacto entregado, incluido el modelo de amenazas,
  el pipeline y las remediaciones.

## 7. Ética y alcance

- Escaneos y pruebas **solo contra la instancia propia** (local o en el pipeline del equipo).
- Prohibido escanear demos públicas de OWASP o sistemas de terceros.
- Sin credenciales reales en el repositorio: todo secreto va en GitHub Secrets.
- Si se despliega en la nube, se usa una cuenta propia, con acceso restringido y recursos destruidos
  al terminar.

## 8. Sobre WebGoat, créditos y licencia

Este repositorio es un fork académico de [OWASP WebGoat](https://github.com/WebGoat/WebGoat),
mantenido por OWASP para enseñar seguridad de aplicaciones web. Se conservan la atribución, los
créditos y la licencia original:

- Licencia: **GPL-2.0-or-later** — ver [`LICENSE.txt`](LICENSE.txt) y [`COPYRIGHT.txt`](COPYRIGHT.txt).
- Guía de contribución original: [`CONTRIBUTING.md`](CONTRIBUTING.md).
- Documentación de la aplicación: [`docs/README.md`](docs/README.md).
- Código de conducta: [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md).

El contenido didáctico de las lecciones pertenece a sus autores originales; las fases de SSDLC,
el pipeline y la documentación de seguridad son aporte del equipo del curso.
