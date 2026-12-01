# Informe técnico — Proyecto final SSDLC sobre OWASP WebGoat

> **Documento consolidado** con las secciones de los tres integrantes: Pablo Siquinajay (1, 2, 3, 4, 8
> y anexo), Ana Lopez (5 y 6a) y Christian Sosa (6b, 7 y 9). Se exporta a
> `security/informe/informe-tecnico.pdf` (15–25 páginas) antes del **martes 1 de diciembre de 2026,
> 18:00**. El texto está resumido a propósito: el detalle completo vive en `security/`.

**Presupuesto de páginas**

| # | Sección | Responsable | Páginas |
|---:|---|---|---:|
| 1 | Portada y resumen ejecutivo | Pablo Siquinajay | 1 |
| 2 | Diagnóstico de madurez inicial | Pablo Siquinajay | 1.5 |
| 3 | Diseño: arquitectura, DFD, datos y ASVS | Pablo Siquinajay | 3 |
| 4 | Modelo de amenazas y matriz de trazabilidad | Pablo Siquinajay | 3 |
| 5 | Pipeline: arquitectura, herramientas y política de bloqueo | Ana Lopez | 3 |
| 6a | Resultados SAST y DAST | Ana Lopez | 2 |
| 6b | Resultados SCA e IaC y priorización | Christian Sosa | 2.5 |
| 7 | Remediación y excepciones | Christian Sosa | 3 |
| 8 | Plan de pentest | Pablo Siquinajay | 2 |
| 9 | Madurez final, lecciones aprendidas y próximos pasos | Christian Sosa y equipo | 2 |
| — | Anexo: uso de IA y enlaces | Pablo Siquinajay | 0.5 |
| | **Total estimado** | | **≈ 23.5** |

---

## 1. Portada y resumen ejecutivo

**Título:** Desarrollo seguro de una aplicación sobre OWASP WebGoat: del diagnóstico de madurez al plan de pentest.

**Integrantes:** Pablo Siquinajay, Ana Lopez y Christian Sosa.

**Aplicación:** fork académico de OWASP WebGoat `2026.v1-SNAPSHOT` (Java 25, Spring Boot 4.x,
HSQLDB, Thymeleaf) con los contextos WebGoat (`:8080`) y WebWolf (`:9090`) en un único contenedor.

**Resumen.** El equipo llevó WebGoat por las ocho fases del ciclo de desarrollo seguro. Se partió de
una línea base de **6 de 45 puntos** en las 15 prácticas de OWASP SAMM, sin modelo de amenazas, sin
pipeline de seguridad y sin proceso de remediación. Al cierre se documentó la arquitectura y el DFD
con cinco límites de confianza, se definieron **24 requisitos ASVS 4.0.3**, se modelaron **16
amenazas STRIDE** con trazabilidad completa a requisitos y a los siete jobs del pipeline, y se
integraron **secretos, SAST, SCA/SBOM, build, IaC, DAST y publicación** con gates reales. Se
corrigieron al menos cinco hallazgos mediante pull requests con evidencia antes/después y se
documentaron las excepciones con VEX. El plan de pentest, basado en las amenazas de prioridad alta
y en OWASP WSTG, cierra la entrega.

**Resultados destacados**

- **Diseño verificable:** DFD de nivel 0 y 1 con actores, procesos, almacenes, 16 flujos y cinco
  límites de confianza; 24 requisitos ASVS con estado y control asociado.
- **Modelo de amenazas:** 16 amenazas, al menos una por categoría STRIDE, todas con impacto,
  probabilidad, prioridad, mitigación y control; los siete jobs del pipeline cubren al menos una.
- **Pipeline:** ejecución en cada PR a `main`, permisos mínimos (`contents: read`), acciones fijadas
  por SHA, reportes como artefactos y gates sin `|| true` ni `continue-on-error`.
- **Gestión:** SBOM CycloneDX, Dependency-Track, VEX, centralización en DefectDojo y política de
  bloqueo justificada por herramienta.
- **Remediación:** correcciones de plataforma (actuator, stack traces, cabeceras, IaC, dependencias)
  sin tocar las vulnerabilidades intencionales de las lecciones.

**Conclusión.** El proyecto demuestra un salto verificable y sostenible de madurez: no se "arregló"
una aplicación deliberadamente vulnerable, se construyó el proceso que la desarrolla, la despliega y
la verifica de forma segura.

## 2. Diagnóstico de madurez inicial

Se evaluó el fork recién clonado con **OWASP SAMM v2.0** (5 funciones, 15 prácticas, niveles 0–3),
antes de los aportes del equipo. La evidencia se tomó de `pom.xml`, los Dockerfiles, las propiedades
de WebGoat y WebWolf, el código del contenedor, las pruebas y el workflow existente. El detalle fila
por fila está en `security/madurez-inicial.md`.

| Función | Nivel inicial (suma de 3 prácticas) | Nivel objetivo al 2-dic |
|---|:---:|:---:|
| Gobernanza | 1 / 9 | 4 / 9 |
| Diseño | 0 / 9 | 5 / 9 |
| Implementación | 2 / 9 | 5 / 9 |
| Verificación | 1 / 9 | 5 / 9 |
| Operaciones | 2 / 9 | 4 / 9 |
| **Total** | **6 / 45** | **23 / 45** |

**Lectura.** La línea base es baja y coherente con un proyecto open source de formación: no había
modelo de amenazas (TA=0), ni requisitos de seguridad (SR=0), ni pruebas de seguridad automatizadas
(ST=0), ni gestión de defectos (DM=0). El build sí era reproducible y existían pruebas funcionales,
lo que explica los niveles 1 en construcción, despliegue, pruebas y operaciones.

**Brechas priorizadas.** (1) Pipeline con SAST/SCA y gates reales; (2) modelo de amenazas con
trazabilidad; (3) DAST en cada PR y escaneo autenticado; (4) IaC endurecida; (5) política de
bloqueo y protección de rama; (6) remediación con evidencia; (7) evaluación final comparada.

> La comparación antes/después se presenta en la sección 9 (madurez final).

## 3. Diseño: arquitectura, DFD, clasificación de datos y ASVS

### 3.1 Arquitectura

WebGoat es un **monolito modular**: un único proceso JVM con dos contextos servlet hijos (WebGoat y
WebWolf) sobre Spring Boot, una base HSQLDB embebida y el filesystem del contenedor. El detalle y los
diagramas están en `security/diseño/arquitectura.md`.

| Componente | Responsabilidad | Tecnología |
|---|---|---|
| Contexto WebGoat (`:8080`) | Lecciones, progreso, usuarios, mailbox y administración | Spring MVC, Thymeleaf, Data JPA, Security |
| Contexto WebWolf (`:9090`) | Request catcher, file server y landing del atacante | Spring MVC, Thymeleaf |
| Persistencia | Usuarios, progreso, correo y esquemas por usuario | HSQLDB en archivo, Flyway, Hibernate sin DDL |
| Frontend | Renderizado servidor y JS de lecciones | Thymeleaf, Bootstrap 5, jQuery |
| Despliegue | Contenedor Docker con publicación en loopback | Docker, Maven Wrapper |

**Decisión de diseño clave:** WebGoat y WebWolf comparten JVM y contenedor, pero tienen contextos,
puertos y sesiones separadas (`JSESSIONID` y `WEBWOLFSESSION`). Esa separación es la base de los
límites de confianza del DFD y de la contención de las lecciones.

### 3.2 DFD y límites de confianza

El DFD de contexto (nivel 0) y el de nivel 1 se documentan en `security/diseño/dfd.md`, con dos
vistas complementarias (interacción y persistencia) y versiones SVG/PNG. Los identificadores son
estables y se reutilizan en el modelo de amenazas.

| Límite | Zona | Riesgo principal |
|---|---|---|
| **TB0** | Navegador/host no confiable | Suplantación, XSS, CSRF e inyección |
| **TB1** | Contexto WebGoat | Abuso de sesión y acceso a datos ajenos |
| **TB2** | Contexto WebWolf | Exfiltración de cookies y uso como host de ataque |
| **TB3** | Almacenes (HSQLDB, filesystem, logs) | Lectura o modificación indebida |
| **TB4** | Contenedor Docker | Exposición fuera de `127.0.0.1` y escape |

Procesos `P1–P7` (autenticación, motor de lecciones, evaluación, mailbox, request catcher, file
server y administración), almacenes `S1–S3` y flujos `F1–F14`. El modelo de amenazas añade `P0`
(runtime del contenedor), `TB5` (terceros) y `F15–F16` (dependencias y OAuth2) para no dejar sin
elemento las amenazas de cadena de suministro y escape de contenedor.

### 3.3 Clasificación de datos

Detalle en `security/diseño/clasificacion-datos.md`.

| Dato | Dónde | Sensibilidad | Control esperado |
|---|---|---|---|
| Credenciales y hashes | `web_goat_user` (S1) | Crítica | Hash fuerte, acceso restringido, sin logs |
| Sesiones (`JSESSIONID`, `WEBWOLFSESSION`) | Navegador y memoria | Alta | `HttpOnly`, `Secure` fuera de local, `SameSite` |
| Progreso e intentos | HSQLDB | Media | Aislamiento por usuario |
| Correo interno | HSQLDB | Media | Lectura solo del propietario |
| Archivos subidos | Filesystem (S2) | Media | Cuota, tipo, rutas normalizadas, sin ejecución |
| Logs y trazas | S3 | Baja–media | Sin secretos, retención y centralización |

### 3.4 Requisitos ASVS

Se seleccionaron **24 requisitos OWASP ASVS 4.0.3** (19 de nivel 1 y 5 de nivel 2) aplicables a
WebGoat; el detalle y la verificación están en `security/diseño/requisitos-asvs.md`.

| Estado | Cantidad | Ejemplos |
|---|---:|---|
| Cumple | 4 | Rotación de sesión, logout, `HttpOnly`, límites de confianza documentados |
| Parcial | 8 | Control de acceso, validación de entrada, escape de salida, métodos HTTP |
| No cumple | 11 | Contraseñas débiles, `NoOpPasswordEncoder`, trazas, logging de auditoría |
| En progreso | 1 | SAST en el pipeline |

De los 11 incumplimientos, **4 son vulnerabilidades intencionales de lecciones** (IDOR, SQLi, XSS,
criptografía y deserialización) y **7 son de plataforma o contenedor**, que se corrigen o justifican
en la Fase 7. Esa distinción evita "arreglar" el material didáctico y concentra el esfuerzo en el
contenedor, la autenticación y el pipeline.

## 4. Modelo de amenazas y matriz de trazabilidad

### 4.1 Método y herramienta

Se aplicó **STRIDE** sobre el DFD de nivel 1 con **OWASP Threat Dragon 2.6** (formato de modelo v2).
El archivo `security/threat-model/webgoat-threat-model.json` valida contra el esquema oficial y se
abre directamente en la herramienta; el catálogo y la matriz están en
`security/threat-model/amenazas.md`.

Reglas aplicadas: STRIDE por tipo de elemento (actor, proceso, almacén y flujo), valoración
cualitativa de impacto y probabilidad, prioridad por combinación de ambos y **trazabilidad
obligatoria** de cada amenaza a un requisito ASVS y a un control verificable.

![Modelo STRIDE de WebGoat y WebWolf exportado desde OWASP Threat Dragon](../threat-model/assets/webgoat-threat-model.png)

*Figura 4.1. DFD de nivel 1 en OWASP Threat Dragon con los límites `TB0–TB5`, los procesos `P0–P7`,
los almacenes `S1–S3` y las 16 amenazas `T-01` a `T-16` adjuntas a sus elementos.*

### 4.2 Cobertura

| Categoría STRIDE | Amenazas | Total |
|---|---|:---:|
| Spoofing | T-01, T-03 | 2 |
| Tampering | T-04, T-05, T-06 | 3 |
| Repudiation | T-07, T-08 | 2 |
| Information disclosure | T-02, T-09, T-10, T-11, T-12 | 5 |
| Denial of service | T-13, T-14 | 2 |
| Elevation of privilege | T-15, T-16 | 2 |
| **Total** | | **16** |

### 4.3 Amenazas prioritarias

| ID | Amenaza | Elemento | Prioridad | Mitigación | ASVS | Control |
|---|---|---|---|:---:|---|---|
| T-01 | Credenciales débiles y sin límite de intentos | P1 | Alta | Política 12+, listas de filtradas, bloqueo | V2.1.1, V2.1.7, V2.2.1 | DAST + revisión |
| T-02 | Sesión expuesta en tránsito HTTP | F1 | Alta | TLS, `Secure`, `SameSite` | V3.4.1, V3.4.3 | DAST |
| T-03 | Suplantación del administrador | P7 | Alta | Secreto fuerte y rotado, sin credenciales en repo | V2.4.1, V4.1.1 | secretos + IaC |
| T-06 | Cadena de suministro | F15 | Alta | Versiones fijas, SBOM, Grype, Dependency-Track | V14.2.1 | SCA + publicación |
| T-09 | Contraseñas en texto plano | S1 | Alta | `PasswordEncoder` fuerte | V2.4.1 | SAST + revisión |
| T-10 | Actuator expone `env`/`configprops` | P7 | Alta | Solo `health`, sin detalles | V14.5.1 | DAST + IaC + PR |
| T-15 | Control de acceso quebrado / IDOR | P7 | Alta | Autorización por servicio, pruebas cruzadas | V4.1.1, V4.2.1 | SAST + DAST |

### 4.4 Trazabilidad y cobertura por control

La matriz completa (16 filas) está en `security/threat-model/amenazas.md` §6. Resumen de cobertura:

| Control | Amenazas cubiertas |
|---|---|
| `secretos` | T-03 |
| `sast` | T-04, T-05, T-07, T-09, T-12, T-15 |
| `sca` | T-06 |
| `build` | T-16 |
| `iac` | T-03, T-05, T-08, T-10, T-11, T-13, T-14, T-16 |
| `dast` | T-01, T-02, T-05, T-10, T-12, T-13, T-14, T-15 |
| `publicacion` | T-06 |

**Ninguna amenaza queda sin control.** Las que no se automatizan por completo se cubren además con
revisión manual documentada.

### 4.5 Excepciones aceptadas

T-04 (inyección SQL de las lecciones) y T-11 (exfiltración vía Request Catcher) son **riesgos
aceptados con VEX** porque son el mecanismo didáctico. Se contiene su alcance (esquema por usuario,
loopback y sesión separada) y no se corrigen. El resto de las vulnerabilidades intencionales de las
lecciones se documenta igual y se excluye justificadamente en los gates.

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

## 7. Remediación y gestión de hallazgos

### 7.1 Gestión centralizada

Todos los reportes del pipeline se importan en **DefectDojo** (producto `OWASP WebGoat`), con un test por herramienta. Se usa `reimport-scan` con `close_old_findings`: cuando un PR corrige algo, el siguiente escaneo lo marca *Mitigated* sin intervención manual. El job `publicacion` consolida los reportes y, si existen los secrets, sube el SBOM y el VEX a Dependency-Track y los hallazgos a DefectDojo. El mismo script (`security/defectdojo/publicar-reportes.sh`) se usa en local para la demo.

Estado actual: 7 tests en el engagement *Demo local* (Gitleaks, Semgrep, Trivy image, Trivy config, Checkov, KICS y ZAP) y un engagement de **línea base** con el estado previo al endurecimiento.

![DefectDojo — producto OWASP WebGoat](../defectdojo/capturas/01-producto-webgoat.png)

![DefectDojo — engagement "Demo local" con los 7 tests](../defectdojo/capturas/02-engagement-demo-local.png)

![DefectDojo — hallazgos activos](../defectdojo/capturas/03-hallazgos-activos.png)

![DefectDojo — hallazgo commons-lang3 marcado como mitigado al reimportar](../defectdojo/capturas/04-commons-lang3-mitigado.png)

![DefectDojo — engagement de línea base (antes del endurecimiento)](../defectdojo/capturas/06-linea-base-antes.png)

### 7.2 Hallazgos corregidos

| ID | Hallazgo | Herramienta | Antes → después | PR |
|---|---|---|---|---|
| R-01 | Capacidades sin restringir | KICS | sin `cap_drop` → `cap_drop: ALL` | IaC hardening |
| R-02 | `security_opt` ausente | KICS | → `no-new-privileges` | IaC hardening |
| R-03 | Healthcheck ausente o roto | KICS / manual | `unhealthy` → `healthy` | IaC hardening |
| R-04 | `COPY --chown` del JAR | KICS | JAR escribible por la app → de root, `0444` | IaC hardening |
| R-05 | CVEs del SO de la imagen | Trivy image | 242 → 4 | IaC hardening |
| R-06 | CVE-2025-48924 commons-lang3 | Grype / Trivy | 3.14.0 → 3.20.0 (DD-41 mitigado) | commons-lang3 |
| R-07 | Actuator `env`/`configprops` expuestos | DAST / revisión | `exposure.include=env, health,configprops` y `show-details=always` → solo `health` y `never` (ASVS V14.5.1, V4.1.1) | `fix/actuator-exposicion` (Pablo Siquinajay) |
| R-08 | Stack traces al cliente | DAST / revisión | `include-stacktrace=always` → `spring.web.error.include-stacktrace=never` en WebGoat y WebWolf (clave obsoleta de Boot 3 corregida; ASVS V7.4.1) | `fix/stacktrace-config` (Pablo Siquinajay) |
| R-09 | Cabeceras de seguridad deshabilitadas (10020, 10021) | ZAP | 4 y 5 instancias → 0 y 0 | #32 (Ana Lopez) |
| R-10 | Path traversal en la subida de WebWolf | Semgrep | 1 ERROR → 0 | #33 (Ana Lopez) |

Regla aplicada: **no se corrigen las vulnerabilidades intencionales de las lecciones**. Las correcciones van al contenedor, la configuración, la infraestructura y las dependencias no marcadas `do not update`.

### 7.3 Excepciones

| Hallazgo | Motivo | Control compensatorio | Registro |
|---|---|---|---|
| XStream 1.4.5 (36 CVEs, 1 en KEV) | Lección *Vulnerable Components* (`do not update`) | Solo localhost, contenedor read-only, sin capacidades | VEX `affected`, excepción del gate, DefectDojo RA #1 (vence 30-jun-2027) |
| CVE-2024-47072 | No alcanzable | — | VEX `not_affected` |
| commons-collections 3.2.1, jjwt | Lecciones de deserialización y JWT | Igual que XStream | Dependabot `ignore` |
| Código de las lecciones (SQLi, XSS…) | Objetivo de formación | Gate SAST *diff-aware* | `sast-analisis.md`, `politica-de-bloqueo.md` |

Toda excepción se da de alta por PR revisado, acotada (nunca se desactiva una herramienta entera) y con vencimiento. Detalle: `security/remediacion.md`.

![DefectDojo — riesgo aceptado de XStream con vencimiento](../defectdojo/capturas/05-riesgo-aceptado-xstream.png)

## 8. Plan de pentest

El plan completo está en `security/pentest-plan.md`. Se entrega **sin ejecutar**, como exige el
hito, y se deriva directamente de las amenazas de prioridad alta del modelo STRIDE.

### 8.1 Alcance y reglas

- **En alcance:** instancia propia en `127.0.0.1` (WebGoat `:8080`, WebWolf `:9090`), contenedor,
  artefactos SBOM/VEX y dos usuarios de prueba más `WEBGOAT_ADMIN`.
- **Fuera de alcance:** demos públicas, sistemas de terceros, el host físico, la red del campus y la
  infraestructura de GitHub.
- **Reglas de enfrentamiento:** ventana de 4 horas en entorno aislado, publicación solo en loopback,
  máximo 200 peticiones/minuto y 20 intentos de autenticación por cuenta, sin datos reales,
  evidencia anonimizada, parada y reinicio ante indisponibilidad, restauración y rotación al cierre.

### 8.2 Metodología y casos priorizados

Se sigue **OWASP WSTG v4.2**: reconocimiento, configuración, identidad/autenticación, autorización,
sesión, validación de entrada, errores, criptografía, lógica de negocio y lado cliente; al final,
retest de cada hallazgo.

| Caso | Amenaza | WSTG | Qué verifica | Prioridad |
|---|---|---|---|---|
| PT-01 | T-01 | ATHN-03, ATHN-07 | Bloqueo por intentos y política de contraseñas | Alta |
| PT-02 | T-02 | ATHN-01, SESS-02 | TLS y atributos de cookie de sesión | Alta |
| PT-03 | T-03 | ATHN-02, ATHN-04 | Credenciales por defecto y acceso a admin | Alta |
| PT-04 | T-15 | ATHZ-02, ATHZ-03, ATHZ-04 | Acceso cruzado e IDOR; escalada vertical | Alta |
| PT-05 | T-10 | CONF-02, CONF-05 | Enumeración de actuator | Alta |
| PT-06 | T-12 | ERRH-01, ERRH-02 | Trazas y rutas internas en errores | Alta |
| PT-07 | T-09 | CONF-02 + revisión | Recuperación de contraseña en claro | Alta |
| PT-08 | T-06 | revisión de cadena de suministro | SBOM vs imagen; críticos no aceptados | Alta |
| PT-09 | T-05 | BUSL-08, BUSL-09, ATHZ-01 | Subidas maliciosas y *path traversal* | Media |
| PT-10 | T-13 | BUSL-05 (acotado) | Ráfaga de 200 peticiones y consumo | Media |
| PT-11 | T-14 | BUSL-08 (acotado) | Cuota de disco en subidas | Media |
| PT-12 | T-04 | INPV-05 | Contención de la SQLi de la lección | Media |
| PT-13 | T-11 | CLNT-01 (contexto de lección) | Aislamiento de WebWolf | Media |

### 8.3 Cronograma y reporte

Cuatro bloques en una sesión: preparación (30 min), reconocimiento/configuración (60), identidad y
autorización (90), entrada y abuso acotado (60) y cierre/reporte (60). El reporte incluye resumen
ejecutivo, metodología, hallazgos con CVSS 3.1, trazabilidad a amenaza/ASVS/control, excepciones,
retest y anexos anonimizados; cada hallazgo se registra en DefectDojo y, si procede, con PR de
remediación enlazado en `security/remediacion.md`.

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

> **Cómo confirmar los valores (1-dic).** Comparar esta tabla contra `security/madurez-final.md` §2. El
> total publicado corresponde a **al congelamiento**: **6/45 → 24/45**, con Verificación en 6/9. Si el
> escaneo DAST autenticado de Ana Lopez no estuviera ejecutado/mergeado, Verificación queda en 5/9 y el
> total en **23/45**. El gráfico de barras comparativo (Mermaid) está en `security/madurez-final.md` §2.

El mayor salto está en **Implementación** (pipeline con gates, SBOM, IaC endurecida y DefectDojo). **Operaciones** es la única función por debajo del objetivo: la gestión de incidentes sigue en nivel 0 y se declara como brecha.

### 9.2 Lecciones aprendidas

- **Un gate que siempre falla no es un gate.** Con las vulnerabilidades intencionales, SAST y SCA fallaban en todos los PRs y se mergeaba con *bypass*. Los gates *diff-aware* y el VEX con excepciones acotadas los convirtieron en controles reales.
- **Endurecer sin probar rompe cosas.** El healthcheck original nunca funcionó (nadie lo había comprobado), y el sistema de archivos de solo lectura rompía una lección. Correr la suite de integración contra el contenedor endurecido detectó las dos cosas.
- **Escanear lo que se despliega.** El SBOM del JAR ve 239 componentes; el `pom.xml` solo ve las dependencias directas.
- **Modelar sobre identificadores estables, no sobre diagramas sueltos.** Mantener los IDs `Pn`, `Sn`, `TBn` y `Fn` del DFD y exportar el JSON editable de Threat Dragon permitió trazar cada amenaza a un requisito ASVS y a un job del pipeline, y reutilizar el mismo modelo en el plan de pentest y en la defensa. (Pablo Siquinajay)
- **La cobertura sin sesión engaña.** El DAST sin sesión solo alcanza 6 URLs; el escaneo autenticado llega a 965 y destapa hallazgos que el pasivo no ve. Igual que en SAST, medir lo que de verdad se ejercita evita un gate que no protege nada. (Ana Lopez)

### 9.3 Próximos pasos

1. Playbook mínimo de respuesta a incidentes (IM).
2. Métricas mensuales desde DefectDojo: hallazgos nuevos por PR y tiempo hasta mitigar.
3. Ejecutar el plan de pentest y automatizar sus casos con el escaneo ZAP autenticado.
4. Revisar el modelo de amenazas en cada cambio de arquitectura.
5. Política de respaldo y retención de datos y reportes.

## Anexo: declaración de uso de IA y enlaces

**Declaración.** El equipo usó un asistente de IA como apoyo para redactar borradores, generar el
JSON del modelo de amenazas desde el DFD y proponer cambios de configuración. Todo el contenido fue
revisado, ejecutado y validado por los integrantes; los cambios se verificaron con el build y las
pruebas del repositorio y el JSON con el esquema oficial de Threat Dragon. No se compartieron
secretos ni datos personales. El equipo puede explicar y defender cada artefacto.

**Enlaces principales**

- Repositorio y portada: `README.md`
- Diseño: `security/diseño/`
- Modelo de amenazas: `security/threat-model/webgoat-threat-model.json` y `amenazas.md`
- Pipeline: `.github/workflows/devsecops.yml`
- Política de bloqueo: `security/politica-de-bloqueo.md`
- Priorización SCA: `security/sca-priorizacion.md`
- Remediación: `security/remediacion.md`
- Plan de pentest: `security/pentest-plan.md`
- Madurez: `security/madurez-inicial.md` y `security/madurez-final.md`
