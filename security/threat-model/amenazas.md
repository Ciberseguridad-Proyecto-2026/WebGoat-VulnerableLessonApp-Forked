# Modelo de amenazas STRIDE y matriz de trazabilidad (Fase 2)

| Campo | Valor |
|---|---|
| Proyecto | Desarrollo Seguro de una Aplicación (SSDLC) — OWASP WebGoat |
| Versión analizada | Fork `2026.v1-SNAPSHOT` (Java 25 / Spring Boot 4.x) |
| Responsable | Pablo Siquinajay — Fase 2 |
| Revisión | Ana Lopez |
| Fecha | 28 de noviembre de 2026 |
| Herramienta | [OWASP Threat Dragon](https://owasp.org/www-project-threat-dragon/) 2.6 (formato de modelo v2) |
| Modelo | [`webgoat-threat-model.json`](webgoat-threat-model.json) |
| Base | [`../diseño/dfd.md`](../diseño/dfd.md) · [`../diseño/arquitectura.md`](../diseño/arquitectura.md) · [`../diseño/requisitos-asvs.md`](../diseño/requisitos-asvs.md) · [`../diseño/clasificacion-datos.md`](../diseño/clasificacion-datos.md) |

## 1. Objetivo y alcance

Este documento aplica **STRIDE** sobre el DFD de nivel 1 de la Fase 1 y entrega:

1. El modelo editable en OWASP Threat Dragon (`webgoat-threat-model.json`).
2. El catálogo de **16 amenazas** (mínimo exigido: 12) con **al menos una por cada categoría STRIDE**.
3. La **matriz de trazabilidad** amenaza → mitigación → requisito ASVS → control del pipeline o revisión manual.

**Alcance:** el proceso JVM único desplegado en Docker con los contextos WebGoat (`:8080`) y WebWolf (`:9090`), su base HSQLDB embebida, el filesystem del contenedor, la cadena de suministro de dependencias y el login social. **Fuera de alcance:** el host físico, la infraestructura de GitHub Actions y el detalle interno de los servicios de terceros (se modelan como flujos de entrada o salida).

> **WebGoat es intencionalmente vulnerable.** Las amenazas que provienen de lecciones (inyección SQL, IDOR, XSS, exfiltración vía WebWolf) se documentan como **riesgo aceptado con VEX** y no se corrigen, conforme a `AGENTS.md`. El modelo protege el contenedor, la autenticación de la plataforma, la cadena de suministro y el pipeline, no el material didáctico.

## 2. Metodología

1. **Entrada:** DFD de nivel 1 con identificadores estables: procesos `P1–P7`, almacenes `S1–S3`, límites `TB0–TB4` y flujos `F1–F14` (`../diseño/dfd.md` §4–§5).
2. **Aplicación de STRIDE** por tipo de elemento, siguiendo la matriz de `../diseño/dfd.md` §6:
   - Actor → *Spoofing*, *Repudiation*.
   - Proceso → las seis categorías.
   - Almacén → *Tampering*, *Repudiation*, *Information disclosure*, *Denial of service*.
   - Flujo → *Tampering*, *Information disclosure*, *Denial of service*.
3. **Priorización** con impacto y probabilidad cualitativos; la prioridad combina ambos y la facilidad de explotación.
4. **Trazabilidad obligatoria:** cada amenaza se enlaza a uno o más de los 24 requisitos ASVS de la Fase 1 y a un control verificable. **Ninguna amenaza queda sin control.**

**Extensiones al DFD (acotadas y explícitas).** El DFD de la Fase 1 no incluía el runtime ni los terceros; para no dejar sin elemento dos amenazas exigidas por la rúbrica se añadieron al modelo, sin alterar los identificadores existentes:

| Extensión | Tipo | Justificación |
|---|---|---|
| `P0 Runtime del contenedor` | Proceso | Permite modelar el escape de contenedor (T-16) sobre un elemento y no sobre un límite de confianza, que Threat Dragon no permite etiquetar con amenazas. |
| `TB5 Proveedores externos` | Límite de confianza | Agrupa la cadena de suministro (T-06) y el login social, que el DFD trataba solo como flujos de salida. |
| `F15 dependencias (build)` | Flujo | Entrada de Maven Central al build de la imagen. |
| `F16 login social OAuth2` | Flujo | Salida hacia el proveedor de identidad. |
| `P7 Administración y actuator` | Proceso (extensión de P7) | El DFD nombraba solo `/service/admin/**`; el modelo incluye también `/actuator/**`, que es la superficie de la amenaza T-10. |

### 2.1 Evidencia del modelo en Threat Dragon

![Modelo STRIDE de WebGoat y WebWolf exportado desde OWASP Threat Dragon](assets/webgoat-threat-model.png)

*Figura 1. DFD de nivel 1 con los límites de confianza `TB0–TB5`, los procesos `P0–P7`, los almacenes `S1–S3` y las 16 amenazas `T-01` a `T-16` adjuntas a sus elementos. Exportado desde OWASP Threat Dragon 2.6; el archivo editable es [`webgoat-threat-model.json`](webgoat-threat-model.json).*

## 3. Escalas de valoración

| Nivel | Impacto | Probabilidad |
|---|---|---|
| **Alto / Alta** | Compromiso de credenciales, sesión, administración o del host; pérdida de confidencialidad o integridad grave. | Explotación trivial o esperable con las herramientas de las lecciones y sin autenticación previa. |
| **Medio / Media** | Afecta a un usuario, a un esquema o a la disponibilidad parcial; requiere condiciones concretas. | Requiere una configuración o una habilidad moderada; plausible en el despliegue del equipo. |
| **Bajo / Baja** | Impacto operativo menor o información de reconocimiento. | Requiere acceso previo al host o condiciones poco frecuentes. |

**Regla de prioridad:** *Alta* si el impacto es alto y la probabilidad es media o alta, o si la explotación es trivial; *Media* si el impacto es medio con probabilidad media/alta, o alto con probabilidad baja; *Baja* en el resto.

## 4. Cobertura STRIDE

| Categoría | Amenazas | Total |
|---|---|:---:|
| **S** — Spoofing | T-01, T-03 | 2 |
| **T** — Tampering | T-04, T-05, T-06 | 3 |
| **R** — Repudiation | T-07, T-08 | 2 |
| **I** — Information disclosure | T-02, T-09, T-10, T-11, T-12 | 5 |
| **D** — Denial of service | T-13, T-14 | 2 |
| **E** — Elevation of privilege | T-15, T-16 | 2 |
| **Total** | | **16** |

## 5. Catálogo de amenazas

| ID | STRIDE | Elemento (DFD) | Amenaza | Impacto | Probabilidad | Prioridad | Estado |
|---|---|---|---|:---:|:---:|:---:|:---:|
| **T-01** | S | P1 Autenticación | Credenciales débiles y sin límite de intentos permiten suplantar usuarios. | Alto | Media | **Alta** | Abierta |
| **T-02** | I | F1 credenciales | Credenciales y sesión viajan por HTTP sin TLS; la cookie no declara `Secure` ni `SameSite`. | Alto | Media | **Alta** | Abierta |
| **T-03** | S | P7 Administración | La cuenta administradora usa una contraseña por variable de entorno, sin rotación y potencialmente por defecto. | Alto | Media | **Alta** | Abierta |
| **T-04** | T | P3 Evaluación | Inyección SQL desde las lecciones altera el esquema del usuario (vulnerabilidad intencional). | Medio | Alta | Media | **Aceptada** (VEX) |
| **T-05** | T | F12 archivos subidos | Archivos manipulados o *path traversal* en el File Server de WebWolf. | Medio | Media | Media | Abierta |
| **T-06** | T | F15 dependencias | Sustitución de dependencias o *typosquatting* en la cadena de suministro. | Alto | Media | **Alta** | Abierta |
| **T-07** | R | P1 Autenticación | Autenticación y registro sin trazas de auditoría. | Medio | Alta | Media | Abierta |
| **T-08** | R | S3 Logs | Logs mutables en stdout, sin retención ni centralización. | Bajo | Media | Baja | Abierta |
| **T-09** | I | S1 HSQLDB | Contraseñas en texto plano (`NoOpPasswordEncoder`). | Alto | Media | **Alta** | Abierta |
| **T-10** | I | P7 Administración y actuator | `env` y `configprops` expuestos sin autenticación. | Alto | Alta | **Alta** | Abierta |
| **T-11** | I | F5 peticiones capturadas | Exfiltración de cookies vía Request Catcher (función didáctica de WebWolf). | Medio | Alta | Media | **Aceptada** (VEX) |
| **T-12** | I | P2 Motor de lecciones | `include-stacktrace=always` devuelve trazas y rutas internas al navegador. | Medio | Alta | Media | Abierta |
| **T-13** | D | P2 Motor de lecciones | Operaciones de lección costosas sin límite de tasa por sesión. | Medio | Media | Media | Abierta |
| **T-14** | D | S2 Filesystem | Subidas repetidas agotan el disco del contenedor. | Bajo | Media | Baja | Abierta |
| **T-15** | E | P7 Administración | Control de acceso quebrado en administración e IDOR de lecciones. | Alto | Media | **Alta** | Abierta |
| **T-16** | E | P0 Runtime del contenedor | Escape de contenedor por configuración insegura (root, capacidades, montajes). | Alto | Baja | Media | Abierta |

**Amenazas de prioridad alta (insumo del plan de pentest):** T-01, T-02, T-03, T-06, T-09, T-10 y T-15.

## 6. Matriz de trazabilidad

Cada fila enlaza la amenaza con su mitigación, el requisito ASVS de `../diseño/requisitos-asvs.md` y el control que la verifica. Los nombres de los jobs son los del pipeline (`secretos`, `sast`, `sca`, `build`, `iac`, `dast`, `publicacion`).

| ID | Mitigación | ASVS | Control que la verifica | Evidencia esperada |
|---|---|---|---|---|
| **T-01** | Política de contraseñas de 12+ caracteres, listas de filtradas, límite de fallos y bloqueo suave. | V2.1.1, V2.1.7, V2.2.1 | **dast** (escaneo autenticado) + revisión manual | Reporte ZAP autenticado en `security/dast/` y pruebas de integración |
| **T-02** | TLS fuera del laboratorio, cookie `Secure` y `SameSite`, `HttpOnly` verificado. | V3.4.1, V3.4.2, V3.4.3 | **dast** (cabeceras y cookies) + revisión de configuración | Reporte ZAP baseline y `Set-Cookie` inspeccionado |
| **T-03** | Secreto fuerte y rotado para `WEBGOAT_ADMIN`, sin credenciales en el repositorio, publicación en `127.0.0.1`. | V2.4.1, V4.1.1 | **secretos** + **iac** + revisión manual | Gitleaks en el PR, `docker-compose.yml` endurecido |
| **T-04** | Aislamiento del esquema por usuario; la lección no se corrige (VEX). | V5.3.4, V5.1.3 | **sast** (Semgrep) + excepción VEX | SARIF del job `sast` y declaración en `security/vex/` |
| **T-05** | Validación de tipo y tamaño, rutas normalizadas, almacenamiento sin ejecución y `read_only`. | V5.1.3, V8.3.1 | **sast** + **dast** + **iac** | SARIF, reporte ZAP y reporte de Checkov/Trivy |
| **T-06** | Versiones y digests fijos, SBOM CycloneDX, Grype, Dependency-Track y Dependabot. | V14.2.1, V10.1.1 | **sca** + **publicacion** | SBOM y reporte Grype en Dependency-Track |
| **T-07** | Registro de eventos de autenticación y administración sin credenciales. | V7.2.1, V7.1.1 | **sast** + revisión manual | Reglas Semgrep y revisión de `log.*` |
| **T-08** | Retención y envío a un colector, logging de solo lectura, procedimiento documentado. | V7.1.1, V7.2.1 | **iac** + revisión manual | Reporte Checkov/Trivy config en `security/iac/` |
| **T-09** | `PasswordEncoder` fuerte (bcrypt/Argon2) con migración de usuarios de prueba. | V2.4.1 | **sast** + revisión manual | SARIF y pruebas de integración de login |
| **T-10** | Exponer solo `health`; proteger el resto con autenticación y rol de administrador. | V14.5.1, V4.1.1 | **dast** + **iac** + PR de remediación | Reporte ZAP y PR antes/después en `security/remediacion.md` |
| **T-11** | Excepción aceptada: WebWolf en `127.0.0.1` y sesión separada; sin datos reales. | V8.3.1, V3.4.2 | **iac** + excepción VEX | `docker-compose.yml` y `security/vex/` |
| **T-12** | `server.error.include-stacktrace=never` y mensajes genéricos. | V7.4.1, V7.1.1 | **dast** + **sast** + PR de remediación | Reporte ZAP y PR antes/después en `security/remediacion.md` |
| **T-13** | Límites de CPU/memoria y timeouts en el compose; límite de peticiones por sesión. | V2.2.1 | **iac** + **dast** | `docker-compose.yml` y reporte ZAP |
| **T-14** | Cuotas y tamaño máximo de subida, volumen acotado y `read_only`. | V5.1.3, V14.5.1 | **iac** + **dast** | Reporte de IaC y configuración de subida |
| **T-15** | Autorización por servicio, *deny-by-default*, pruebas de acceso cruzado y DAST con dos usuarios. | V4.1.1, V4.2.1 | **sast** + **dast** + revisión manual | SARIF, reporte ZAP autenticado y pruebas de integración |
| **T-16** | UID no root, `cap_drop: [ALL]`, `no-new-privileges`, `read_only`, digest fijo y límites. | V14.5.1, V5.5.1 | **iac** + **build** | Checkov/Trivy config y `trivy image` en `security/iac/` |

### 6.1 Cobertura por control

| Control | Amenazas | Total |
|---|---|:---:|
| **secretos** | T-03 | 1 |
| **sast** | T-04, T-05, T-07, T-09, T-12, T-15 | 6 |
| **sca** | T-06 | 1 |
| **build** (imagen) | T-16 | 1 |
| **iac** | T-03, T-05, T-08, T-10, T-11, T-13, T-14, T-16 | 8 |
| **dast** | T-01, T-02, T-05, T-10, T-12, T-13, T-14, T-15 | 8 |
| **publicacion** | T-06 | 1 |

Los siete jobs del pipeline verifican al menos una amenaza; las amenazas que no se pueden automatizar por completo (T-07, T-09, parte de T-01, T-03 y T-15) se cubren además con revisión manual documentada.

## 7. Amenazas por elemento del DFD

| Elemento | Amenazas |
|---|---|
| P1 Autenticación | T-01, T-07 |
| P2 Motor de lecciones | T-12, T-13 |
| P3 Evaluación de respuestas | T-04 |
| P4 Mailbox | — |
| P5 Request Catcher | — |
| P6 File Server | — |
| P7 Administración y actuator | T-03, T-10, T-15 |
| P0 Runtime del contenedor | T-16 |
| S1 HSQLDB | T-09 |
| S2 Filesystem | T-14 |
| S3 Logs | T-08 |
| F1 credenciales | T-02 |
| F5 peticiones capturadas | T-11 |
| F12 archivos subidos | T-05 |
| F15 dependencias (build) | T-06 |
| F16 login social OAuth2 | — |

Los elementos sin amenazas explícitas (P4, P5, P6, F16 y el actor OAuth2) quedan cubiertos por las amenazas de los flujos y procesos con los que intercambian datos; se mantienen en el diagrama para conservar la trazabilidad con el DFD.

## 8. Riesgos aceptados y excepciones

| ID | Riesgo | Justificación | Tratamiento |
|---|---|---|---|
| T-04 | Inyección SQL de las lecciones | Vulnerabilidad intencional del material de formación; corregirla rompe el ejercicio. | Riesgo aceptado con VEX; se aísla el esquema y se evita que el patrón se propague al contenedor. |
| T-11 | Exfiltración de cookies vía Request Catcher | Es el mecanismo didáctico de WebWolf. | Riesgo aceptado; publicación solo en loopback y sesión separada. |
| Lecciones vulnerables (IDOR, XSS, criptografía, deserialización) | V4.2.1, V5.3.3, V5.5.1, V6.2.5 | Intencionales; documentadas en `requisitos-asvs.md` y en la política de bloqueo. | Excepciones con VEX y exclusión justificada en los gates. |

## 9. Cómo abrir y mantener el modelo

1. Abrir OWASP Threat Dragon (aplicación de escritorio o versión web).
2. **Open existing model** → seleccionar `security/threat-model/webgoat-threat-model.json`.
3. El diagrama muestra los límites `TB0–TB5`, los procesos `P0–P7`, los almacenes `S1–S3` y los flujos `F1–F16`; las amenazas abiertas se resaltan en rojo.
4. Para revisar una amenaza: doble clic en el elemento → pestaña de amenazas → leer título `T-nn`, descripción y mitigación.
5. El modelo se validó contra el esquema oficial v2 de Threat Dragon con `ajv validate --allow-union-types` y contra el parseo JSON; no requiere correcciones al importar.
6. **Mantenimiento:** si cambia el DFD, actualizar primero `../diseño/dfd.md` y después el diagrama y las tablas de este documento en el mismo PR.

## 10. Limitaciones

- La probabilidad es cualitativa y se basa en el despliegue local del equipo, no en datos históricos de explotación.
- No se modelan en profundidad los servicios de terceros ni la infraestructura de GitHub Actions; se representan como flujos y límites de confianza.
- Las amenazas T-10 y T-12 se marcan como abiertas hasta que se mergeen los PR de remediación de la Fase 7; el enlace se actualizará en `security/remediacion.md`.

---

**Documentos relacionados:** [`webgoat-threat-model.json`](webgoat-threat-model.json) · [`../diseño/dfd.md`](../diseño/dfd.md) · [`../diseño/requisitos-asvs.md`](../diseño/requisitos-asvs.md) · plan de pentest de la Fase 8 (`security/pentest-plan.md`, se redacta a continuación)
