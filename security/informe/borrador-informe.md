# Borrador del documento técnico — Proyecto final SSDLC sobre OWASP WebGoat

> **Uso de este archivo.** Es el borrador en Markdown de las secciones que corresponden a Pablo
> Siquinajay (1, 2, 3, 4, 8 y anexo). Se pega en el documento compartido, se completan las
> secciones 5, 6, 7 y 9 con los aportes de Ana Lopez y Christian Sosa, se controla el rango de
> **15 a 25 páginas** y se exporta a `security/informe/informe-tecnico.pdf` antes del
> **martes 1 de diciembre de 2026, 18:00**.
>
> Las marcas `[COMPLETAR: …]` indican el contenido que aporta otro integrante o evidencia que se
> enlaza al repositorio. El texto está resumido a propósito: el detalle completo vive en `security/`.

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

**Aplicación:** fork académico de OWASP WebGoat `2026.x-SNAPSHOT` (Java 25, Spring Boot 4.x,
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
- **Remediación:** correcciones de plataforma (actuator, stack traces, IaC, dependencias) sin tocar
  las vulnerabilidades intencionales de las lecciones.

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

> **[COMPLETAR — Ana Lopez, ≈3 páginas]** Contenido mínimo:
>
> 1. Diagrama de jobs y dependencias: `secretos`, `sast`, `sca`, `build`, `iac`, `dast`, `publicacion`.
> 2. Herramientas y justificación: Gitleaks, Semgrep + reglas propias, Syft/Grype, Checkov/Trivy,
>    ZAP baseline y Automation Framework, Dependency-Track y DefectDojo.
> 3. Permisos mínimos (`contents: read`), acciones fijadas por SHA, artefactos y SARIF.
> 4. Gates diff-aware de SAST y SCA con VEX; demostración de un gate que falla y se revierte.
> 5. Resumen de `security/politica-de-bloqueo.md`: qué bloquea, qué avisa, umbral y excepción.
> 6. Protección de rama con los siete checks obligatorios y sin bypass.

## 6a. Resultados SAST y DAST

> **[COMPLETAR — Ana Lopez, ≈2 páginas]** Contenido mínimo:
>
> 1. SAST: reglas aplicadas, SARIF, top 5 hallazgos (verdadero/falso positivo y causa) y captura del
>    IDE. Enlace a `security/sast-analisis.md`.
> 2. DAST: ZAP baseline en PR con `.zap/rules.tsv`, full scan local y escaneo autenticado
>    (`.zap/plan.yaml`); justificación de que el API scan no aplica (no hay OpenAPI).
> 3. Top 5 DAST: clasificación, causa y si es intencional de una lección o del contenedor.
> 4. Tabla de resultados antes/después de las remediaciones de cabeceras, cookies o errores.

## 6b. Resultados SCA e IaC y priorización

> **[COMPLETAR — Christian Sosa, ≈2.5 páginas]** Contenido mínimo:
>
> 1. SBOM CycloneDX, reporte Grype, escaneo de licencias y política en Dependency-Track.
> 2. Priorización con CVSS, EPSS, CISA KEV y alcanzabilidad; caso VEX de XStream.
> 3. IaC: Dockerfile y compose endurecidos, reportes Checkov/Trivy **antes y después** con el conteo
>    de hallazgos.
> 4. `trivy image` sobre la imagen construida en el job `build` y umbral de bloqueo.

## 7. Remediación y excepciones

> **[COMPLETAR — Christian Sosa, ≈3 páginas]** Contenido mínimo:
>
> 1. Tabla de los **6 o más hallazgos corregidos**: herramienta, ID en DefectDojo, PR, antes/después
>    y verificación. Enlace a `security/remediacion.md`.
> 2. Capturas de DefectDojo con hallazgos de Gitleaks, Semgrep, Grype, Trivy y ZAP.
> 3. Excepciones documentadas: XStream (dependencia `do not update`), lecciones intencionales y
>    `server.error` / Request Catcher, cada una con su VEX y justificación.
> 4. Contribución de Pablo Siquinajay: actuator (solo `health`, sin detalles; ASVS V14.5.1/V4.1.1) y
>    stack traces (`never` en WebGoat y WebWolf, incluida la clave obsoleta de Boot 3 en WebWolf;
>    ASVS V7.4.1), con pruebas de la lección en verde.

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

> **[COMPLETAR — Christian Sosa (madurez) y los tres integrantes (lecciones), ≈2 páginas]**
>
> 1. Repetir la tabla SAMM de 15 prácticas con evidencia enlazable y comparar 6/45 → objetivo.
> 2. Gráfico o tabla antes/después por función y justificación de los niveles no alcanzados.
> 3. Lecciones aprendidas (una por integrante) y próximos pasos técnicos: TLS, `PasswordEncoder`
>    fuerte, rate limiting, centralización de logs, ampliación del DAST autenticado y automatización
>    de la publicación en DefectDojo.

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
