# Remediación de hallazgos y excepciones (Fase 7)

**Responsable del registro:** Christian Sosa
**Gestión centralizada:** DefectDojo, producto `OWASP WebGoat` ([`defectdojo/README.md`](defectdojo/README.md))
**Última actualización:** 29-nov-2026

**Regla común.** No se corrigen las vulnerabilidades intencionales de las lecciones (SQLi, XSS, XXE, deserialización, etc.) porque romperían la aplicación de formación (`AGENTS.md`). Las correcciones van al contenedor, la configuración, la infraestructura, el pipeline y las dependencias que no estén marcadas `do not update`. Lo intencional se documenta como excepción (§3).

Meta del equipo: cada integrante corrige al menos 2 hallazgos con su propio PR (6 en total; la rúbrica exige 5).

## 1. Hallazgos corregidos

Los IDs son los del DefectDojo local de la demo (DD-n). Un PR puede cerrar varios hallazgos de la misma causa; cada uno se lista por separado.

| ID | Herramienta · hallazgo | Severidad | DefectDojo | Responsable | PR | Antes | Después | Verificación |
|---|---|---|---|---|---|---|---|---|
| R-01 | KICS · *Container Capabilities Unrestricted* | Medium | DD-322 (mitigado) | Christian Sosa | PR de `feat/iac-hardening` | Despliegue sin `cap_drop` | `cap_drop: [ALL]` en `infra/docker-compose.yml` | KICS antes 4 → después 0 accionables ([`iac/`](iac/README.md)) |
| R-02 | KICS · *Security Opt Not Set* | Medium | DD-324 (mitigado) | Christian Sosa | PR de `feat/iac-hardening` | Sin `no-new-privileges` | `security_opt: [no-new-privileges:true]` | KICS después: sin el hallazgo |
| R-03 | KICS · *Healthcheck Not Set* (y healthcheck roto del Dockerfile original) | Medium | DD-323 (mitigado) | Christian Sosa | PR de `feat/iac-hardening` | `HEALTHCHECK` con `curl`, que no existe en la imagen: contenedor siempre `unhealthy` | `HealthCheck.java` sin curl, en la imagen y en el compose | `docker inspect`: `healthy` a los 30 s; 47/47 pruebas REST |
| R-04 | KICS · *Chown Flag Exists* | Low | DD-325 (mitigado) | Christian Sosa | PR de `feat/iac-hardening` | JAR propiedad del usuario de la app | JAR de root con `--chmod=0444` | KICS después: sin el hallazgo |
| R-05 | Trivy image · CVEs del SO de la imagen base | 229 Medium, 13 Low | Engagement *Línea base*, test 5 | Christian Sosa | PR de `feat/iac-hardening` | `eclipse-temurin:25-jdk-noble` por etiqueta: 242 CVEs | `eclipse-temurin:25-jdk-alpine@sha256:22edbb10…`: 4 CVEs | [`iac/antes/trivy-image.json`](iac/antes/trivy-image.json) vs [`iac/despues/trivy-image.json`](iac/despues/trivy-image.json) |
| R-06 | Trivy image / Grype · **CVE-2025-48924** `commons-lang3` 3.14.0 | Medium (CVSS 5.3) | **DD-41 (mitigado automáticamente al reimportar)** | Christian Sosa | PR de `fix/commons-lang3` | 3.14.0 (37 hallazgos SCA) | 3.20.0 (36: solo XStream de la lección) | 398 pruebas unitarias OK; Trivy sobre el JAR sin el CVE ([captura](defectdojo/capturas/04-commons-lang3-mitigado.png)) |
| R-07 | Revisión de configuración + DAST · **Actuator `env`/`configprops` públicos** (amenaza T-10) | High | DD-358 (activo hasta el merge) | Pablo Siquinajay | PR de Pablo (pendiente) | `management.endpoints.web.exposure.include=env, health,configprops` y `management.endpoint.health.show-details=always`: `/actuator/env` y `/configprops` responden **200 sin sesión** | `include=health` y `show-details=never`: `env`/`configprops` **302** sin sesión y **404** con sesión; `/actuator/health` **200** solo con `status` | Pruebas de la lección y `curl` (§1.1) |
| R-08 | Revisión de configuración + DAST · **Stack traces en respuestas de error** (amenaza T-12) | Medium | DD-359 (activo hasta el merge) | Pablo Siquinajay | PR de Pablo (pendiente) | `spring.web.error.include-stacktrace=always` en WebGoat (los 404/405 devuelven `trace`) y clave obsoleta `server.error.include-stacktrace=always` en WebWolf | `spring.web.error.include-stacktrace=never` en WebGoat y WebWolf: las respuestas de error ya no incluyen `trace` | Pruebas y respuesta de error sin `trace` (§1.1) |
| R-09 | ZAP (DAST) · **Cabeceras de seguridad desactivadas** en el contenedor (`WebSecurityConfig`: `headers.disable()`): reglas 10020 *Anti-clickjacking* y 10021 *X-Content-Type-Options* (Top 5 DAST #3) | Medium | test ZAP (se cierra al reimportar) | Ana Lopez | [#32](https://github.com/Ciberseguridad-Proyecto-2026/WebGoat-VulnerableLessonApp-Forked/pull/32) | 10020: 4 instancias · 10021: 5 · WARN-NEW: 9 | Cabeceras por defecto de Spring Security con `X-Frame-Options: SAMEORIGIN`: 10020: **0** · 10021: **0** · WARN-NEW: 7. CSP queda como riesgo residual (E-05) | `SecurityHeadersTest` ✅; ZAP baseline antes/después ([`dast/baseline-cabeceras-despues.json`](dast/baseline-cabeceras-despues.json)); 10020 y 10021 pasan a **FAIL** en `.zap/rules.tsv` para evitar regresiones |
| R-10 | Semgrep (SAST) · **`tainted-file-path` (ERROR)**: path traversal en la subida de archivos de WebWolf (`webwolf/FileServer.java`), el único ERROR fuera de las lecciones | High | test Semgrep (se cierra al reimportar) | Ana Lopez | [#33](https://github.com/Ciberseguridad-Proyecto-2026/WebGoat-VulnerableLessonApp-Forked/pull/33) | `importFile` usaba `getOriginalFilename()`: con `../../evil.txt` escribía fuera de la carpeta del usuario | Solo el nombre del archivo (`Path.getFileName()`), destino normalizado y rechazado si sale de la carpeta del usuario | Test `shouldNotWriteOutsideTheUserDirectory` falla antes y pasa después (5/5); Semgrep sobre `FileServer.java`: 1 ERROR → 0 |
| R-11 | Grype (gate SCA con VEX) · **CVE-2026-116561 y CVE-2026-118028** en `tomcat-embed-core` 11.0.27 (+6 High en core y websocket) | Critical | se registra al importar el run del PR | Christian Sosa | PR de `fix/tomcat-11.0.29` | Tomcat 11.0.27 (el que trae Spring Boot 4.1.2): 2 Critical y 6 High | `tomcat.version` = 11.0.29: los 8 se cierran; queda CVE-2026-133325, que no aplica (E-08) | 398 pruebas unitarias OK; el JAR contiene `tomcat-embed-*-11.0.29.jar`; gate `sca` en el run completo del pipeline |

R-07 y R-08 se cierran cuando se mergee el PR de Pablo Siquinajay (hoy siguen en `main` `exposure.include=env, health,configprops` e `include-stacktrace=always`). Al reimportar los escaneos del pipeline en DefectDojo, R-09 y R-10 pasan a *Mitigated* solos.

### 1.1 Evidencia de R-07 y R-08 (curl, 29-nov-2026)

Antes: contenedor con la configuración actual de `main`. Después: el mismo contenedor arrancado con la configuración propuesta por Pablo Siquinajay (`--management.endpoints.web.exposure.include=health --management.endpoint.health.show-details=never --spring.web.error.include-stacktrace=never`). Al mergear su PR hay que repetir la prueba sobre `main` y cerrar DD-358 y DD-359.

| Petición | Antes | Después |
|---|---|---|
| `GET /WebGoat/actuator/env` sin sesión | **200** (variables de entorno) | 302 → login |
| `GET /WebGoat/actuator/env` con sesión | 200 | **404** |
| `GET /WebGoat/actuator/configprops` sin sesión / con sesión | **200** / 200 | 302 / **404** |
| `GET /WebGoat/actuator/health` | 200 con detalle de las bases HSQLDB | 200, solo `{"status":"UP"}` y grupos |
| `GET /WebGoat/SqlInjection/attack2` (405) | JSON con `"trace": "org.springframework.web.HttpRequestMethodNotSupportedException…"` | JSON sin `trace` |
| `GET /WebGoat/lesson/progress/xyz` (404) | JSON con `"trace": "…NoResourceFoundException…"` | JSON sin `trace` |
| `GET /WebWolf/fileupload` (405) | JSON sin `trace` (la clave `server.error.*` ya no se aplica en Spring Boot 4) | Igual; el cambio en WebWolf deja la configuración explícita y vigente |

El reporte DAST del pipeline (ZAP baseline) también sirve de evidencia al comparar el run de `main` con el del PR.

### Cómo se verifica una corrección

1. El PR muestra el antes y el después (diff y reporte de la herramienta).
2. Los 7 checks del pipeline pasan sin *bypass*.
3. Al reimportar el escaneo en DefectDojo (`publicar-reportes.sh`), el hallazgo pasa a *Mitigated* solo (`close_old_findings`). Para IaC sobre la línea base se cierra a mano con una nota que enlaza este documento.

## 2. Resumen

| Integrante | Hallazgos corregidos | PRs |
|---|---:|---:|
| Christian Sosa | 7 (R-01 a R-06, R-11) | 3 |
| Pablo Siquinajay | 2 (R-07, R-08; verificados, PR pendiente) | 0 de 2 |
| Ana Lopez | 2 (R-09, R-10) | 2 |
| **Total** | **11**: 9 corregidos en `main` (7 de Christian Sosa y 2 de Ana Lopez) + 2 de Pablo Siquinajay a la espera de su PR. Mínimo exigido: 5 | **5** de 7 previstos |

## 3. Excepciones

Una excepción es un hallazgo real que **no se corrige** a propósito. Cada una queda registrada en tres lugares coherentes: el VEX o la configuración del gate, DefectDojo (riesgo aceptado con vencimiento) y esta tabla.

| ID | Hallazgo | Motivo | Control compensatorio | Dónde está registrada | Vence |
|---|---|---|---|---|---|
| E-01 | **XStream 1.4.5**: 36 CVEs (1 Critical CVE-2013-7285; CVE-2021-39144 en CISA KEV) | Es la vulnerabilidad que enseña la lección *Vulnerable Components* (`pom.xml`: `do not update necessary for lesson`) | Solo en `127.0.0.1`, contenedor `read_only`, `cap_drop: ALL`, UID 10001, sin `wget`/`nc`/`apk` | VEX `affected` en [`vex/vex-webgoat.json`](vex/vex-webgoat.json); excepción del gate acotada a `xstream` 1.4.5 en [`vex/grype-excepciones.yaml`](vex/grype-excepciones.yaml); DefectDojo **RA #1** (36 hallazgos) | 30-jun-2027 |
| E-02 | CVE-2024-47072 (XStream, `BinaryStreamDriver`) | No alcanzable: WebGoat usa el driver XML por defecto | — | VEX `not_affected` / `vulnerable_code_not_in_execute_path` | — |
| E-03 | CVE-2025-48924 (commons-lang3) | Era `not_affected` (no se llama a `ClassUtils.getClass`), y además **se corrigió** (R-06) | — | VEX `not_affected`, hoy sin efecto | Cerrada |
| E-04 | `commons-collections` 3.2.1 y `jjwt` antiguos | Exigidos por las lecciones de deserialización y JWT (`do not update`) | Mismo aislamiento que E-01 | `.github/dependabot.yml` (`ignore`). Hoy Grype no les asocia ningún CVE, así que no necesitan regla en el gate | Revisión semestral |
| E-05 | Vulnerabilidades intencionales del código de las lecciones (Semgrep: 20 en `lessons/`; ZAP: CSRF desactivado a propósito en `WebSecurityConfig`; sin CSP porque la UI y las lecciones de XSS usan scripts inline, WARN 10038) | Objetivo de formación | Gate SAST *diff-aware*: solo bloquea lo que **introduce** un PR. Las reglas ZAP están justificadas en `.zap/rules.tsv` | [`sast-analisis.md`](sast-analisis.md), [`politica-de-bloqueo.md`](politica-de-bloqueo.md) (Ana Lopez) | — |
| E-06 | 4 CVEs MEDIUM del SO (`libexpat`, `zlib`) en la imagen endurecida | Con parche en Alpine, todavía no incluido en el digest fijado | Por debajo del umbral del gate (HIGH/CRITICAL). Dependabot `docker` propone el digest nuevo | [`iac/README.md`](iac/README.md) §3 | Próximo digest |
| E-07 | KICS INFO: volumen compartido `webgoat-data` | Necesario para la persistencia con el sistema de archivos en solo lectura | Volumen montado solo por este servicio | [`iac/README.md`](iac/README.md) §3 | — |
| E-08 | **CVE-2026-133325** en `tomcat-embed-core` 11.0.29 (Critical según Apache; Important según Red Hat) | Solo afecta a clústeres de Tomcat con TLS 1.3 + TLS-PSK. El JAR de WebGoat no contiene `catalina-tribes` ni `catalina-ha` y no configura clustering. La versión corregida (11.0.30) aún no está en Maven Central | No aplica: no hay clúster | VEX `not_affected` / `vulnerable_code_not_present` en [`vex/vex-webgoat.json`](vex/vex-webgoat.json) | Al publicarse Tomcat 11.0.30 (Dependabot) |

### Proceso para dar de alta una excepción

1. El responsable del dominio abre un PR que agrega la regla **acotada** (paquete + versión, ID de regla o ruta). No se aceptan comodines ni desactivar una herramienta entera.
2. El PR incluye la justificación (por qué no se corrige y qué control compensa), el VEX si es SCA, y la fila en esta tabla con fecha de vencimiento.
3. Otro integrante lo revisa y aprueba (revisión obligatoria de la protección de rama).
4. Tras el merge, el hallazgo se marca *Risk Accepted* en DefectDojo con el mismo vencimiento.
5. Al vencer, se revisa: se renueva con nueva justificación o se corrige.
