# Borrador para el informe técnico: secciones 6b, 7 y 9

**Autor:** Christian Sosa · **Para:** Pablo Siquinajay (ensamblado del PDF) · **Extensión prevista:** 6b ≈ 2,5 págs. · 7 ≈ 3 págs. · 9 ≈ 2 págs.

> Texto listo para pegar en el documento compartido. Las tablas resumen. El detalle completo queda enlazado al repositorio.

---

## 6b. Resultados SCA e IaC y priorización

### 6b.1 Análisis de composición (SCA)

El SBOM se genera con Syft **desde el JAR ejecutable** y no desde `pom.xml`, porque el *fat JAR* de Spring Boot contiene exactamente lo que se despliega, transitivas incluidas: 239 componentes en formato CycloneDX. Grype y Dependency-Track 4.14 coinciden en el resultado inicial: **37 vulnerabilidades** (1 Critical, 22 High, 14 Medium) en solo dos componentes: `xstream` 1.4.5 (36) y `commons-lang3` 3.14.0 (1). El stack principal (Spring Boot 4.1, Tomcat 11, Jackson, HSQLDB, Log4j API) no tiene CVEs conocidos.

**Priorización.** Se aplicó un orden fijo: primero CISA KEV, luego alcanzabilidad, después EPSS y por último CVSS, siempre con el contexto de WebGoat:

| CVE · librería | CVSS | EPSS | KEV | ¿Alcanzable? | Prioridad | Decisión |
|---|---|---|---|---|---|---|
| CVE-2021-39144 · xstream | 8.5 | 0,981 | Sí | Sí | P1 | Excepción (lección) |
| CVE-2013-7285 · xstream | 9.8 | 0,844 | No | Sí (es la lección) | P1 | Excepción (lección) |
| CVE-2020-26217 · xstream | 8.8 | 0,850 | No | Sí | P2 | Excepción (lección) |
| CVE-2024-47072 · xstream | 7.5 | 0,020 | No | No (`BinaryStreamDriver` no se usa) | P4 | VEX `not_affected` |
| CVE-2025-48924 · commons-lang3 | 5.3 | 0,026 | No | No (`ClassUtils.getClass` no se invoca) | P4 | VEX `not_affected` y **corregido** (3.20.0) |

Tabla completa de 8 CVEs: `security/sca-priorizacion.md`.

**Gate SCA sin bypass.** Hasta la Fase 4, el job `sca` fallaba siempre por el Critical de XStream y se mergeaba con *bypass* de administrador. Para la entrega final, Grype recibe el **VEX** (OpenVEX, 4 declaraciones) y una **excepción acotada a paquete y versión** (`xstream` 1.4.5, `security/vex/grype-excepciones.yaml`). El gate sigue fallando con cualquier Critical nuevo en otro componente, o si cambia la versión de XStream, pero no con la excepción aceptada. Además se conserva un escaneo completo informativo (`grype-completo.sarif`) para no ocultar nada.

**Licencias.** La etapa SCA analiza también las licencias del SBOM con Trivy. El umbral bloquea las licencias *forbidden*: AGPL, SSPL, BUSL, Elastic, Commons Clause y CC-BY-NC, incompatibles con redistribuir la imagen bajo GPL-2.0. Resultado actual: 168 *notice*, 12 *reciprocal* (EPL), 9 *restricted* (GPL/LGPL, compatibles con el proyecto), 19 *unknown* (URLs no normalizadas, revisión manual) y **0 forbidden**. Se probó que el gate funciona: al declarar MIT como prohibida a modo de prueba, el job termina con código 1.

### 6b.2 IaC e imagen

Se endureció el despliegue en `infra/` y se midió con tres analizadores, porque Trivy y Checkov no evalúan `docker-compose.yml` y KICS sí.

| Métrica | Antes | Después |
|---|---:|---:|
| KICS (Dockerfile + compose) | 3 Medium, 1 Low | 1 Info |
| Trivy image: CVEs del SO | 242 | 4 (−98 %) |
| Checkov | 31/31 ok | 48/48 ok |
| Healthcheck | siempre `unhealthy` (llamaba a `curl`, que no existe en la imagen) | `healthy` |
| Pruebas REST contra el contenedor | — | 47/47 |

Controles: base Alpine **fijada por digest**, UID numérico 10001, sin `apk`/`wget`/`nc`, sin bits setuid, JAR de root en solo lectura, `read_only`, `cap_drop: ALL`, `no-new-privileges`, puertos solo en `127.0.0.1` y límites de CPU, memoria y procesos. Se mantiene el **JDK** porque la lección *SQL Injection 10b* compila Java en tiempo de ejecución, y `/bin/sh` porque lo usa la lección *Command Injection*.

Al endurecer aparecieron dos regresiones, y las dos se resolvieron en la infraestructura sin tocar las lecciones: `javax.tools` escribía en el directorio de trabajo (ahora es un tmpfs) y la lección de deserialización compara horas locales (ahora `TZ` es configurable). El job `iac` bloquea con misconfiguraciones HIGH o CRITICAL (Trivy), cualquier check fallido (Checkov), hallazgos MEDIUM o superiores (KICS), y CVEs del SO HIGH/CRITICAL con parche o secretos en la imagen.

---

## 7. Remediación y gestión de hallazgos

### 7.1 Gestión centralizada

Todos los reportes del pipeline se importan en **DefectDojo** (producto `OWASP WebGoat`), con un test por herramienta. Se usa `reimport-scan` con `close_old_findings`: cuando un PR corrige algo, el siguiente escaneo lo marca *Mitigated* sin intervención manual. El job `publicacion` consolida los reportes y, si existen los secrets, sube el SBOM y el VEX a Dependency-Track y los hallazgos a DefectDojo. El mismo script (`security/defectdojo/publicar-reportes.sh`) se usa en local para la demo.

Estado actual: 7 tests en el engagement *Demo local* (Gitleaks, Semgrep, Trivy image, Trivy config, Checkov, KICS y ZAP) y un engagement de **línea base** con el estado previo al endurecimiento.

*[Insertar capturas: `security/defectdojo/capturas/02-engagement-demo-local.png` y `04-commons-lang3-mitigado.png`]*

### 7.2 Hallazgos corregidos

| ID | Hallazgo | Herramienta | Antes → después | PR |
|---|---|---|---|---|
| R-01 | Capacidades sin restringir | KICS | sin `cap_drop` → `cap_drop: ALL` | IaC hardening |
| R-02 | `security_opt` ausente | KICS | → `no-new-privileges` | IaC hardening |
| R-03 | Healthcheck ausente o roto | KICS / manual | `unhealthy` → `healthy` | IaC hardening |
| R-04 | `COPY --chown` del JAR | KICS | JAR escribible por la app → de root, `0444` | IaC hardening |
| R-05 | CVEs del SO de la imagen | Trivy image | 242 → 4 | IaC hardening |
| R-06 | CVE-2025-48924 commons-lang3 | Grype / Trivy | 3.14.0 → 3.20.0 (DD-41 mitigado) | commons-lang3 |
| R-07, R-08 | Actuator `env`/`configprops` públicos y stack traces | Revisión de configuración + DAST | Verificado con `curl`; se cierra con el PR de Pablo Siquinajay | *[PR de Pablo]* |
| R-09 | Cabeceras de seguridad desactivadas en el contenedor | ZAP | 10020: 4 → 0 · 10021: 5 → 0 | #32 (Ana Lopez) |
| R-10 | Path traversal en la subida de archivos de WebWolf | Semgrep | 1 ERROR → 0; test de exploit falla → pasa | #33 (Ana Lopez) |

Regla aplicada: **no se corrigen las vulnerabilidades intencionales de las lecciones**. Las correcciones van al contenedor, la configuración, la infraestructura y las dependencias no marcadas `do not update`.

### 7.3 Excepciones

| Hallazgo | Motivo | Control compensatorio | Registro |
|---|---|---|---|
| XStream 1.4.5 (36 CVEs, 1 en KEV) | Lección *Vulnerable Components* (`do not update`) | Solo localhost, contenedor read-only, sin capacidades | VEX `affected`, excepción del gate, DefectDojo RA #1 (vence 30-jun-2027) |
| CVE-2024-47072 | No alcanzable | — | VEX `not_affected` |
| commons-collections 3.2.1, jjwt | Lecciones de deserialización y JWT | Igual que XStream | Dependabot `ignore` |
| Código de las lecciones (SQLi, XSS…) | Objetivo de formación | Gate SAST *diff-aware* | `sast-analisis.md`, `politica-de-bloqueo.md` |

Toda excepción se da de alta por PR revisado, acotada (nunca se desactiva una herramienta entera) y con vencimiento. Detalle: `security/remediacion.md`.

---

## 9. Madurez final, lecciones aprendidas y próximos pasos

### 9.1 Madurez antes y después (OWASP SAMM v2)

Se repitió la evaluación de la Fase 0 con la misma tabla y escala.

| Función | Antes | Después | Objetivo |
|---|:---:|:---:|:---:|
| Gobernanza | 1 | 4 | 4 |
| Diseño | 0 | 5 | 5 |
| Implementación | 2 | 6 | 5 |
| Verificación | 1 | 6 | 5 |
| Operaciones | 2 | 3 | 4 |
| **Total** | **6 / 45** | **24 / 45** | **23 / 45** |

*[Insertar el gráfico de `security/madurez-final.md`. Valores confirmados contra `main` el 1-dic.]*

El mayor salto está en **Implementación** (pipeline con gates, SBOM, IaC endurecida y DefectDojo). **Operaciones** es la única función por debajo del objetivo: la gestión de incidentes sigue en nivel 0 y se declara como brecha.

### 9.2 Lecciones aprendidas *(a completar con aportes de los tres)*

- **Un gate que siempre falla no es un gate.** Con las vulnerabilidades intencionales, SAST y SCA fallaban en todos los PRs y se mergeaba con *bypass*. Los gates *diff-aware* y el VEX con excepciones acotadas los convirtieron en controles reales.
- **Endurecer sin probar rompe cosas.** El healthcheck original nunca funcionó (nadie lo había comprobado), y el sistema de archivos de solo lectura rompía una lección. Correr la suite de integración contra el contenedor endurecido detectó las dos cosas.
- **Escanear lo que se despliega.** El SBOM del JAR ve 239 componentes; el `pom.xml` solo ve las dependencias directas.
- *[Pablo Siquinajay: lección sobre el modelo de amenazas]*
- *[Ana Lopez: lección sobre el pipeline y DAST]*

### 9.3 Próximos pasos

1. Playbook mínimo de respuesta a incidentes (IM).
2. Métricas mensuales desde DefectDojo: hallazgos nuevos por PR y tiempo hasta mitigar.
3. Ejecutar el plan de pentest y automatizar sus casos con el escaneo ZAP autenticado.
4. Revisar el modelo de amenazas en cada cambio de arquitectura.
5. Política de respaldo y retención de datos y reportes.
