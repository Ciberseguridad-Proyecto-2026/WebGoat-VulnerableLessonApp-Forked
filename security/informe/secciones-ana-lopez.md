# Borrador para el informe técnico: secciones 5 y 6a

**Autora:** Ana Lopez · **Para:** Pablo Siquinajay (ensamblado del PDF) · **Extensión prevista:** 5 ≈ 3 págs. · 6a ≈ 2 págs.

> Texto listo para pegar en el documento compartido. Las tablas resumen. El detalle completo queda enlazado al repositorio.

---

## 5. Pipeline: arquitectura, herramientas y política de bloqueo

### 5.1 Arquitectura del pipeline

El pipeline (`.github/workflows/devsecops.yml`) se ejecuta en **cada pull request hacia `main`** y de forma manual (`workflow_dispatch`). Tiene **7 etapas** en el orden que piden las instrucciones:

    secretos ─┐
    sast ─────┼──► build ──┬──► iac ───┐
    sca ──────┘            └──► dast ──┴──► publicacion

- `secretos`, `sast` y `sca` corren en paralelo y analizan el código y las dependencias sin ejecutar nada.
- `build` solo se ejecuta si los tres pasan (`needs: [secretos, sast, sca]`). Compila el JAR, construye la imagen con `infra/Dockerfile` (endurecido por Christian Sosa) y la guarda como artefacto `webgoat-image` con `docker save`.
- `iac` y `dast` reutilizan **la misma imagen** del artefacto. Así se prueba exactamente lo que se construyó.
- `publicacion` consolida los reportes de todas las etapas y, si están configurados los secrets, envía el SBOM a Dependency-Track y los hallazgos a DefectDojo.

**Evidencia:** en el PR #27 las 7 etapas terminaron en verde, con todos sus reportes como artefactos (`security/pipeline/capturas/pipeline-06-pr27-siete-checks-verde.png`).

### 5.2 Herramientas elegidas y justificación

| Etapa | Herramienta | Por qué esta |
|---|---|---|
| `secretos` | Gitleaks 8.30.1 | Binario único, salida SARIF, escanea un rango de commits (`base..head`), así que solo mira lo que introduce el PR |
| `sast` | Semgrep 1.185.0 (`p/java`, `p/owasp-top-ten` + 3 reglas propias) | Reglas legibles y extensibles (reglas propias = punto extra), salida SARIF y modo **diff-aware** (`--baseline-commit`) |
| `sca` | Syft + Grype + Trivy (licencias) | SBOM CycloneDX desde el JAR que se despliega; Grype admite **VEX**; Trivy clasifica licencias |
| `build` | Maven Wrapper + Docker | Mismo comando en local y en CI; imagen reutilizable por `iac` y `dast` |
| `iac` | Trivy config, Checkov, KICS y Trivy image | Tres motores de IaC con umbrales distintos y escaneo de la imagen real |
| `dast` | OWASP ZAP 2.17.0 baseline + `.zap/rules.tsv` | Escaneo pasivo rápido apto para cada PR, con reglas versionadas que separan qué bloquea y qué avisa |
| `publicacion` | Dependency-Track y DefectDojo | Inventario de componentes y gestión centralizada de hallazgos |

### 5.3 Seguridad del propio pipeline

- **Mínimo privilegio:** `permissions: contents: read` en el workflow y en cada job; `persist-credentials: false` en cada checkout.
- **Cadena de suministro:** todas las acciones de terceros están **fijadas por SHA de commit**. Gitleaks y Trivy se instalan con versión fija y **verificación de checksum SHA-256**; ZAP y KICS se usan **fijados por digest**. Dependabot propone las actualizaciones.
- **Sin inyección en los scripts:** los valores del evento (por ejemplo, el SHA base del PR) se pasan por `env:` y no se interpolan con `${{ }}` dentro de `run:`.
- **Sin secretos en el repositorio:** las credenciales de Dependency-Track y DefectDojo están en GitHub Secrets; las del escaneo autenticado de ZAP, en variables de entorno.
- **Reportes siempre disponibles:** los pasos que suben artefactos usan `if: always()`, así el reporte queda aunque el gate falle, sin cambiar el resultado del job.

### 5.4 Gates reales y el problema de una aplicación intencionalmente vulnerable

WebGoat contiene vulnerabilidades **a propósito** (SQLi, XSS, XXE, XStream 1.4.5…) que **no se corrigen**, porque romperían la formación (AGENTS.md). Al inicio, `sast` y `sca` fallaban en **todos** los PRs (22 hallazgos ERROR y un Critical de XStream), y el equipo tuvo que mergear con *bypass* de administrador (PRs #13, #14 y #15). Un gate que siempre falla no protege nada.

La solución fue **bloquear lo nuevo sin ocultar lo existente**:

| Gate | Antes | Después |
|---|---|---|
| `sast` | Escaneaba todo y fallaba siempre por las lecciones | **Diff-aware:** `semgrep --baseline-commit <base del PR>` bloquea solo los ERROR **nuevos**; el escaneo completo se conserva como reporte informativo (`semgrep-completo.sarif`) |
| `sca` | Fallaba siempre por XStream | Grype recibe el **VEX** y una excepción acotada a **paquete + versión** (Christian Sosa); bloquea cualquier Critical nuevo |
| `dast` | No existía | Bloquea solo con reglas FAIL de `.zap/rules.tsv` |

**Demostración de que los gates bloquean:** en una rama temporal se marcó como FAIL la regla 10020 de ZAP (cabecera anti-clickjacking ausente). El job `dast` terminó en rojo con `FAIL-NEW: 1` y código de salida 1 (run 46175544031), y al revertirlo volvió a verde. Ningún gate usa `|| true` ni `continue-on-error`.

### 5.5 Política de bloqueo (resumen)

Detalle completo, con el proceso de excepción por herramienta: `security/politica-de-bloqueo.md`.

| Herramienta | Bloquea | Solo avisa |
|---|---|---|
| Gitleaks | Cualquier secreto en los commits del PR | — |
| Semgrep | ERROR **nuevos** en el PR | WARNING, INFO y el escaneo completo |
| Grype | Critical no cubierto por VEX ni excepción | High, Medium, Low |
| Trivy (licencias) | Licencia *forbidden* | restricted, reciprocal, unknown |
| Trivy config | HIGH y CRITICAL en `infra/` | MEDIUM, LOW |
| Checkov | Cualquier check fallido | — |
| KICS | MEDIUM o superior | LOW, INFO |
| Trivy image | HIGH/CRITICAL con parche en el SO; secretos en capas | Sin parche; librerías Java (las controla `sca`) |
| ZAP | Reglas FAIL de `.zap/rules.tsv` (13) | 46 reglas WARN; 8 IGNORE |

**Excepciones:** nunca se desactiva un gate. Se usan los mecanismos propios de cada herramienta (VEX, excepción por paquete+versión, `nosemgrep`, `.gitleaksignore`, cambio de acción en `rules.tsv`), siempre en un PR justificado y aprobado por otro integrante. Vigentes: XStream 1.4.5 (lección), vulnerabilidades de las lecciones (SAST), CSRF deshabilitado (lo necesitan las lecciones de CSRF y WebWolf) y HSTS y cookie `Secure` (no hay TLS en local ni en CI).

### 5.6 Protección de la rama `main`

| Regla | Configuración |
|---|---|
| Pull request obligatorio | Sí |
| Aprobaciones | 2, con descarte de aprobaciones al subir commits nuevos |
| Checks obligatorios | `secretos`, `sast`, `sca`, `build`, `iac`, `dast`, `publicacion` |
| Rama actualizada antes del merge | Sí |
| Bypass | **No permitido**, ni para administradores |

Capturas: `security/pipeline/capturas/pipeline-07` a `pipeline-09`.

---

## 6a. Resultados SAST y DAST

### 6a.1 SAST (Semgrep)

**Configuración:** `p/java` + `p/owasp-top-ten` + 3 reglas propias (`.semgrep/reglas-sast.yml`: SQL por concatenación con `Statement`, hash débil MD5/SHA-1 y credencial en código), con salida **SARIF** subida como artefacto en cada PR. También se usa la extensión de Semgrep en VS Code (`security/vscode-semgrep-sqli.png`).

**Resultado del escaneo completo** (informativo, `semgrep-completo.sarif`):

| Zona | ERROR | WARNING |
|---|---|---|
| Lecciones (vulnerabilidades intencionales) | 21 | 18 |
| Contenedor y WebWolf | 1 | 9 |
| Reportes HTML de ZAP versionados (`security/dast/`) | 0 | 184 |

Los 184 WARNING de los reportes de ZAP son ruido: la regla `plaintext-http-link` encuentra enlaces `http://` dentro de los propios reportes. **Mejora pendiente:** excluir `security/**/*.html` con un `.semgrepignore`.

**Top 5 SAST** (detalle: `security/sast-analisis.md`):

| # | Hallazgo | Archivo | Severidad | Clasificación |
|---|---|---|---|---|
| 1 | Inyección SQL por concatenación (incluye una regla propia) | `lessons/sqlinjection/introduction/SqlInjectionLesson5a.java` | ERROR | Verdadero positivo, intencional |
| 2 | SQLi en `ORDER BY` pese a usar `PreparedStatement` | `lessons/sqlinjection/mitigation/Servers.java` | ERROR | Verdadero positivo, intencional |
| 3 | Path traversal con lista negra evadible | `lessons/pathtraversal/ProfileUploadRetrieval.java` | ERROR | Verdadero positivo, intencional |
| 4 | XXE con entidades externas habilitadas | `lessons/challenges/challenge2/ChainedXmlService.java` | ERROR | Verdadero positivo, intencional |
| 5 | Credencial "hardcodeada" (regla propia) | `lessons/sqlinjection/advanced/SqlInjectionLesson6b.java` | WARNING | Falso positivo |

El único ERROR **fuera de las lecciones**, `tainted-file-path` en `webwolf/FileServer.java`, **se corrigió** en el PR #33 (sección 6a.4).

### 6a.2 DAST (OWASP ZAP)

| Escaneo | Dónde | URLs | Resultado |
|---|---|---|---|
| Baseline con `.zap/rules.tsv` | Cada PR (job `dast`) | 21 | 0 FAIL, 9 WARN, 2 IGNORE |
| Full scan (activo, sin sesión) | Local, instancia propia | 6 | 0 FAIL, 6 WARN, 136 reglas PASS |
| **Autenticado** (`.zap/plan.yaml`, Automation Framework) | Local, instancia propia | **965** | 2 High, 7 Medium, 2 Low, 7 Info |

- **Escaneo autenticado:** login por formulario con un usuario de prueba creado solo para el escaneo (credenciales en variables de entorno, nunca versionadas), verificación de sesión por *poll*, spider clásico + Ajax spider (las lecciones se cargan con JavaScript) y escaneo activo acotado a 25 minutos. Sin sesión, ZAP solo llega a 6 URLs; con sesión, a 965.
- **API scan: no aplica.** WebGoat no expone una especificación OpenAPI (no hay springdoc ni swagger en `pom.xml`), así que `zap-api-scan.py` no tiene qué importar. Los endpoints REST se cubren con el escaneo autenticado.
- **Limitaciones resueltas:** en Mac con Apple Silicon fue necesario ejecutar ZAP como `linux/amd64` (la imagen ARM no trae geckodriver), usar una URL fija porque ZAP no sustituye variables en `pollUrl`, y desactivar la regla DOM XSS, que se colgaba con la emulación.

### 6a.3 Top 5 DAST

Detalle: `security/dast/dast-analisis.md`.

| # | Hallazgo (ID ZAP) | Riesgo | Clasificación | Origen | Decisión |
|---|---|---|---|---|---|
| 1 | Spring Actuator `env` y `configprops` accesibles sin sesión (40042 + verificación manual) | High | Verdadero positivo | Contenedor | Remediar (Pablo Siquinajay) |
| 2 | Librerías JS vulnerables: underscore 1.10.2, bootstrap 3.1.1, jquery 2.1.4 (10003) | High / Medium | Verdadero positivo | Contenedor | Documentar; **SCA no las ve** porque están copiadas en `static/js/libs`, no son dependencias Maven |
| 3 | Cabeceras de seguridad deshabilitadas (10020, 10021, 10038, 10063) | Medium / Low | Verdadero positivo | Contenedor (`headers().disable()`) | **Corregido** en el PR #32 |
| 4 | SQL Injection en el parámetro `lang` (40018) | High | **Falso positivo** | Contenedor | `lang` lo procesa `LocaleChangeInterceptor`, no SQL; el error 500 sí es real (manejo de errores) |
| 5 | Sin tokens anti-CSRF y cookie sin `SameSite` (10202, 10054) | Medium / Low | Verdadero positivo, intencional | Contenedor | Excepción: lo necesitan las lecciones de CSRF y WebWolf |

**Lección:** SAST, SCA y DAST se complementan. El hallazgo 2 no lo detecta SCA, y el hallazgo 4 muestra por qué todo resultado DAST se verifica a mano antes de tratarlo como vulnerabilidad.

### 6a.4 Remediaciones de Ana Lopez: antes y después

| PR | Herramienta | Hallazgo | Antes | Después | Verificación |
|---|---|---|---|---|---|
| #32 | ZAP | Cabeceras de seguridad (10020, 10021) | 10020: 4 instancias; 10021: 5 | **0 y 0** (WARN-NEW de 9 a 7) | `SecurityHeadersTest` y baseline "después"; las reglas pasan a **FAIL** en `rules.tsv` para impedir regresiones |
| #33 | Semgrep | Path traversal en la subida de WebWolf (`tainted-file-path`, ERROR) | El test escribe `evil.txt` fuera de la carpeta del usuario; Semgrep: 1 ERROR | Test 5/5 en verde; Semgrep: **0 hallazgos** | `FileServerTest.shouldNotWriteOutsideTheUserDirectory` |

Evidencias: `security/pipeline/capturas/rem-01` a `rem-06`.