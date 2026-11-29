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
| R-07 | Configuración · Actuator expone `env` y `configprops` | — | pendiente de importar | Pablo Siquinajay | pendiente | `management.endpoints.web.exposure.include=env, health,configprops` | — | — |
| R-08 | Configuración (fuera de lecciones) | — | — | Pablo Siquinajay | pendiente | — | — | — |
| R-09 | ZAP · cabeceras o cookies en WebWolf o en el contenedor | — | test 11 (ZAP) | Ana Lopez | pendiente | — | — | — |
| R-10 | Semgrep · hallazgo fuera de las lecciones. Candidato: credencial fija de `webgoat-admin` en `container/users/DefaultUserInitializer.java:27` | — | test 10 (Semgrep) | Ana Lopez | pendiente | — | — | — |

Las filas R-07 a R-10 las completa cada responsable al abrir su PR. Hay que actualizar la columna DefectDojo después de reimportar el escaneo del PR mergeado.

### Cómo se verifica una corrección

1. El PR muestra el antes y el después (diff y reporte de la herramienta).
2. Los 7 checks del pipeline pasan sin *bypass*.
3. Al reimportar el escaneo en DefectDojo (`publicar-reportes.sh`), el hallazgo pasa a *Mitigated* solo (`close_old_findings`). Para IaC sobre la línea base se cierra a mano con una nota que enlaza este documento.

## 2. Resumen

| Integrante | Hallazgos corregidos | PRs |
|---|---:|---:|
| Christian Sosa | 6 (R-01 a R-06) | 2 |
| Pablo Siquinajay | 0 de 2 (pendiente) | 0 |
| Ana Lopez | 0 de 2 (pendiente) | 0 |
| **Total** | **6** (mínimo exigido: 5) | **2** de 6 previstos |

## 3. Excepciones

Una excepción es un hallazgo real que **no se corrige** a propósito. Cada una queda registrada en tres lugares coherentes: el VEX o la configuración del gate, DefectDojo (riesgo aceptado con vencimiento) y esta tabla.

| ID | Hallazgo | Motivo | Control compensatorio | Dónde está registrada | Vence |
|---|---|---|---|---|---|
| E-01 | **XStream 1.4.5**: 36 CVEs (1 Critical CVE-2013-7285; CVE-2021-39144 en CISA KEV) | Es la vulnerabilidad que enseña la lección *Vulnerable Components* (`pom.xml`: `do not update necessary for lesson`) | Solo en `127.0.0.1`, contenedor `read_only`, `cap_drop: ALL`, UID 10001, sin `wget`/`nc`/`apk` | VEX `affected` en [`vex/vex-webgoat.json`](vex/vex-webgoat.json); excepción del gate acotada a `xstream` 1.4.5 en [`vex/grype-excepciones.yaml`](vex/grype-excepciones.yaml); DefectDojo **RA #1** (36 hallazgos) | 30-jun-2027 |
| E-02 | CVE-2024-47072 (XStream, `BinaryStreamDriver`) | No alcanzable: WebGoat usa el driver XML por defecto | — | VEX `not_affected` / `vulnerable_code_not_in_execute_path` | — |
| E-03 | CVE-2025-48924 (commons-lang3) | Era `not_affected` (no se llama a `ClassUtils.getClass`), y además **se corrigió** (R-06) | — | VEX `not_affected`, hoy sin efecto | Cerrada |
| E-04 | **`jjwt` 0.9.1** (CVE-2024-31033, CVSS 9.1 en NVD, en disputa) y `commons-collections` 3.2.1 | API antigua que usan a propósito las lecciones JWT (`lessons/jwt/`) y de deserialización | Mismo aislamiento que E-01 | Excepción del gate acotada a `jjwt` 0.9.1 en [`vex/grype-excepciones.yaml`](vex/grype-excepciones.yaml); `.github/dependabot.yml` (`ignore`) | 30-jun-2027 |
| E-05 | Vulnerabilidades intencionales del código de las lecciones (Semgrep: 20 en `lessons/`; ZAP: CSRF y cabeceras desactivadas a propósito en `WebSecurityConfig`) | Objetivo de formación | Gate SAST *diff-aware*: solo bloquea lo que **introduce** un PR. Las reglas ZAP están justificadas en `.zap/rules.tsv` | [`sast-analisis.md`](sast-analisis.md), [`politica-de-bloqueo.md`](politica-de-bloqueo.md) (Ana Lopez) | — |
| E-06 | 4 CVEs MEDIUM del SO (`libexpat`, `zlib`) en la imagen endurecida | Con parche en Alpine, todavía no incluido en el digest fijado | Por debajo del umbral del gate (HIGH/CRITICAL). Dependabot `docker` propone el digest nuevo | [`iac/README.md`](iac/README.md) §3 | Próximo digest |
| E-07 | KICS INFO: volumen compartido `webgoat-data` | Necesario para la persistencia con el sistema de archivos en solo lectura | Volumen montado solo por este servicio | [`iac/README.md`](iac/README.md) §3 | — |

### Proceso para dar de alta una excepción

1. El responsable del dominio abre un PR que agrega la regla **acotada** (paquete + versión, ID de regla o ruta). No se aceptan comodines ni desactivar una herramienta entera.
2. El PR incluye la justificación (por qué no se corrige y qué control compensa), el VEX si es SCA, y la fila en esta tabla con fecha de vencimiento.
3. Otro integrante lo revisa y aprueba (revisión obligatoria de la protección de rama).
4. Tras el merge, el hallazgo se marca *Risk Accepted* en DefectDojo con el mismo vencimiento.
5. Al vencer, se revisa: se renueva con nueva justificación o se corrige.
