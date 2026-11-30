# Análisis DAST - OWASP ZAP (Fase 6)

## 1. Alcance y ética

- Objetivo: solo la instancia propia del equipo, contenedor `webgoat:ci` en local (`webgoat-local`, red Docker `zapnet`) y el contenedor levantado dentro del runner de GitHub Actions. No se escanearon demos públicas ni sistemas de terceros.
- Versión: ZAP 2.17.0, imagen `ghcr.io/zaproxy/zaproxy` fijada por digest `sha256:9624669d…f328af`.
- Usuario del escaneo autenticado: `zapscanner`, creado solo para este fin. La contraseña es aleatoria (`openssl rand -hex 4`) y se pasa por variable de entorno (`ZAP_USER` / `ZAP_PASS`); nunca se versiona.

## 2. Escaneos realizados

| Escaneo | Dónde | Configuración | URLs | Resultado | Reporte |
|---|---|---|---|---|---|
| Baseline (sin reglas) | Local | `zap-baseline.py` | 6 | 0 FAIL / 6 WARN | [HTML](baseline-local-antes.html) · [JSON](baseline-local-antes.json) |
| Baseline con reglas | Local | `-c .zap/rules.tsv` | 21 | 0 FAIL / 9 WARN / 2 IGNORE | [HTML](baseline-local-con-reglas.html) · [JSON](baseline-local-con-reglas.json) |
| Baseline en el pipeline | CI (job `dast`) | `-c .zap/rules.tsv -I` | 21 | 0 FAIL / 9 WARN (run 46173154325) | Artefacto `zap-baseline` |
| Gate bloqueando | CI (rama temporal) | Regla 10020 en FAIL | 21 | 1 FAIL → job en rojo (run 46175544031) | Artefacto `zap-baseline` |
| Full scan (activo, sin sesión) | Local | `zap-full-scan.py -m 5` | 6 | 0 FAIL / 6 WARN, 136 reglas PASS | [HTML](full-scan-local.html) · [JSON](full-scan-local.json) |
| Autenticado (Automation Framework) | Local | [`.zap/plan.yaml`](../../.zap/plan.yaml) | **965** | 2 High / 7 Medium / 2 Low / 7 Info | [HTML](zap-autenticado.html) · [JSON](zap-autenticado.json) |

### Por qué el escaneo autenticado es necesario

Sin sesión, ZAP solo alcanza `/WebGoat/login` y `/WebGoat/registration` (6 a 21 URLs). Las lecciones y la interfaz principal están detrás del login. Con `plan.yaml` (login por formulario, verificación por poll a `/WebGoat/service/lessonmenu.mvc`, spider clásico + Ajax spider) la cobertura sube a **965 URLs**, e incluye páginas de lecciones como `HijackSession.lesson` y `SpoofCookie.lesson`.

### API scan: no aplica

WebGoat no expone una especificación OpenAPI: `pom.xml` no incluye springdoc, swagger ni openapi (0 coincidencias), y no existen `/v3/api-docs` ni `/swagger-ui.html`. Sin especificación, `zap-api-scan.py` no tiene qué importar. Los endpoints REST de las lecciones se cubren con el escaneo autenticado.

## 3. Top 5 hallazgos DAST

| # | Hallazgo (ID ZAP) | Riesgo | Verdadero / Falso positivo | Origen | Decisión |
|---|---|---|---|---|---|
| 1 | Spring Actuator expuesto sin autenticación (40042 + verificación manual) | High | **Verdadero** | Contenedor | Remediar (PR de Pablo Siquinajay) |
| 2 | Librerías JavaScript vulnerables (10003) | High / Medium | **Verdadero** | Contenedor (UI) | Remediar o documentar |
| 3 | Cabeceras de seguridad ausentes (10020, 10021, 10038, 10063, 90004) | Medium / Low | **Verdadero** | Contenedor | Remediar (PR de Ana Lopez) |
| 4 | SQL Injection en `lang` (40018) y Format String (30002) | High / Medium | **Falso positivo** (el error 500 sí es real) | Contenedor | Documentar; el 500 es un hallazgo de manejo de errores |
| 5 | Sin tokens anti-CSRF (10202) y cookie sin `SameSite` (10054) | Medium / Low | **Verdadero**, intencional | Contenedor, por diseño de las lecciones | Excepción documentada |

### 1. Spring Actuator expuesto sin autenticación

- **Evidencia:** ZAP (40042) obtuvo `/WebGoat/actuator/health` con detalles de las bases HSQLDB. La verificación manual confirmó `200` sin sesión en `/WebGoat/actuator`, `/WebGoat/actuator/env` y `/WebGoat/actuator/configprops`.
- **Causa:** `WebSecurityConfig.java` incluye `"/actuator/**"` en `permitAll()` (líneas 35 a 46) y `application-webgoat.properties` expone `env, health, configprops` con `show-details=always`.
- **Nota:** la regla 40042 en el full scan sin sesión dio PASS (falso negativo), porque busca `/actuator` en la raíz y WebGoat lo publica bajo `/WebGoat`.
- **Impacto:** divulgación de configuración y del entorno de ejecución.

### 2. Librerías JavaScript vulnerables

- **Evidencia:** underscore 1.10.2 (CVE-2021-23358), bootstrap 3.1.1 (CVE-2019-8331, CVE-2018-14040, entre otras), jquery 2.1.4 y jquery-ui 1.10.4.
- **Causa:** están copiadas en `src/main/resources/webgoat/static/js/libs/`. No son dependencias Maven, así que **Syft y Grype (job `sca`) no las ven**: DAST cubre un punto ciego de SCA.

### 3. Cabeceras de seguridad ausentes

- **Evidencia:** faltan `X-Frame-Options`, `X-Content-Type-Options`, `Content-Security-Policy`, `Permissions-Policy` y `Cross-Origin-*` en `login`, `start.mvc` y en las lecciones.
- **Causa:** `WebSecurityConfig.java`, línea 72: `.headers(headers -> headers.disable())`, en el contenedor, no en una lección.

### 4. SQL Injection en `lang`: falso positivo

- **Evidencia:** `GET /WebGoat/start.mvc?lang=es'` → `HTTP/1.1 500`.
- **Análisis:** `lang` no llega a ninguna consulta SQL. Lo procesa `LocaleChangeInterceptor` (`MvcConfiguration.java`, líneas 209 a 211), que lanza una excepción ante un locale inválido. ZAP interpreta el 500 como indicio de SQLi. El Format String (30002) tiene la misma causa.
- **Lo que sí es real:** una entrada inválida produce un error 500 no controlado.

### 5. Sin tokens anti-CSRF y cookie sin `SameSite`

- **Evidencia:** formularios de `login`, `registration` y lecciones sin token; `JSESSIONID` sin `SameSite`.
- **Causa:** `WebSecurityConfig.java`, línea 71: `.csrf(csrf -> csrf.disable())`. WebGoat lo desactiva globalmente porque las lecciones de CSRF y las peticiones desde WebWolf dependen de ello.
- **Decisión:** excepción documentada. Corregirlo rompería lecciones (AGENTS.md: no corregir vulnerabilidades de lecciones).

## 4. Gate DAST en el pipeline

- El job `dast` ejecuta ZAP baseline con [`.zap/rules.tsv`](../../.zap/rules.tsv) y `-I`: **bloquea solo con reglas FAIL** (11 reglas que hoy no aparecen), avisa con WARN (48) e ignora lo que no aplica (8, por ejemplo HSTS sin TLS).
- Se demostró que el gate bloquea: al marcar la regla 10020 como FAIL, el job terminó con `FAIL-NEW: 1` y código 1 (run 46175544031).

## 5. Limitaciones y decisiones técnicas

| Problema | Causa | Decisión |
|---|---|---|
| El Ajax spider no arrancaba en Mac Apple Silicon | La imagen ARM de ZAP no trae geckodriver | Ejecutar ZAP con `--platform linux/amd64` (misma arquitectura que el runner) |
| La sesión no se verificaba | ZAP no sustituye variables en `pollUrl` | URL fija `http://webgoat:8080/WebGoat` + alias de red `webgoat` en local |
| Contenedor terminado por OOM | Docker con 7.6 GB compartidos con otros proyectos | Docker a 12 GB y `numberOfBrowsers: 2` |
| La regla DOM XSS (40026) se colgaba | Requiere navegador; inestable con emulación | Desactivada en `policyDefinition` (`threshold: "off"`) |
| El escaneo activo no cubre los POST de cada ejercicio | Las respuestas de las lecciones se envían por formularios JavaScript | Se cubren en el plan de pentest manual (Fase 8) |

## 6. Evidencias

| Captura | Contenido |
|---|---|
| [dast-01](capturas/dast-01-baseline-local-resumen.png) | Baseline local sin reglas |
| [dast-02](capturas/dast-02-baseline-local-con-rules-tsv.png) | Baseline local con `rules.tsv` |
| [dast-03](capturas/dast-03-ci-resumen-zap.png) | Resumen ZAP en el pipeline |
| [dast-04](capturas/dast-04-ci-artifacts-zap.png) | Artefactos del pipeline |
| [dast-05](capturas/dast-05-gate-falla-regla-10020.png) | Gate DAST bloqueando |
| [dast-06](capturas/dast-06-full-scan-local-resumen.png) | Full scan local |
| [dast-07](capturas/dast-07-zap-autenticado-progreso.png) | Escaneo autenticado (ejecución) |
| [dast-08](capturas/dast-08-zap-autenticado-reporte.png) | Escaneo autenticado (reporte) |