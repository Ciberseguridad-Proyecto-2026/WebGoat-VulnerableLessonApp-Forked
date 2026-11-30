# Política de bloqueo del pipeline DevSecOps

Pipeline: [`.github/workflows/devsecops.yml`](../.github/workflows/devsecops.yml) · Se ejecuta en cada pull request hacia `main` y de forma manual (`workflow_dispatch`).

## 1. Principios

1. **Gates reales:** un gate termina con código distinto de cero cuando se cumple su umbral. Ningún gate usa `|| true` ni `continue-on-error`. Los pasos con `if: always()` solo suben reportes o resúmenes; no cambian el resultado del job.
2. **Bloquear lo nuevo, ver todo:** WebGoat es intencionalmente vulnerable y sus lecciones no se corrigen (AGENTS.md). Por eso los gates bloquean lo que introduce el PR o lo que no está aceptado, y cada herramienta guarda además un reporte completo informativo.
3. **Mínimo privilegio y cadena de suministro:** `permissions: contents: read` a nivel de workflow y de job; `persist-credentials: false`; acciones de terceros fijadas por SHA; herramientas con versión fija y verificación de checksum (gitleaks, Trivy) o fijadas por digest (ZAP, KICS); los valores del evento se pasan por `env:`, no interpolados en `run:`.
4. **Sin secretos en el repositorio:** las URL y tokens de Dependency-Track y DefectDojo van en GitHub Secrets (`DTRACK_URL`, `DTRACK_API_KEY`, `DEFECTDOJO_URL`, `DEFECTDOJO_TOKEN`). Las credenciales del escaneo autenticado de ZAP van en variables de entorno.

## 2. Orden de las etapas

| Orden | Job | Depende de | Tipo |
|---|---|---|---|
| 1 | `secretos` | — | Gate |
| 2 | `sast` | — | Gate |
| 3 | `sca` | — | Gate |
| 4 | `build` | `secretos`, `sast`, `sca` | Requisito (si no construye, no hay imagen que probar) |
| 5 | `iac` | `build` | Gate |
| 6 | `dast` | `build` | Gate |
| 7 | `publicacion` | todos los anteriores | Publicación (no bloquea por hallazgos) |

## 3. Qué bloquea y qué solo avisa, por herramienta

| Herramienta | Job | **Bloquea** (umbral) | Solo avisa | Justificación |
|---|---|---|---|---|
| gitleaks 8.30.1 | `secretos` | Cualquier secreto en los commits del PR (`base..head`) | — | Un secreto filtrado no se puede "des-publicar". No se escanea todo el historial porque las lecciones traen secretos de ejemplo a propósito. |
| Semgrep 1.185.0 (`p/java`, `p/owasp-top-ten`, [reglas propias](../.semgrep/reglas-sast.yml)) | `sast` | Hallazgos de severidad ERROR nuevos respecto al commit base del PR (`--baseline-commit`) | WARNING e INFO; escaneo completo (`semgrep-completo.sarif`, 114 hallazgos preexistentes) | Los ERROR preexistentes son vulnerabilidades intencionales de las lecciones. Bloquearlos impediría cualquier merge sin aportar seguridad. |
| Grype (sobre el SBOM de Syft) | `sca` | Critical no cubierto por el VEX ni por una excepción aceptada | High, Medium, Low; reporte completo (`grype-completo.sarif`) | Un Critical alcanzable en una dependencia es explotable sin tocar el código. High se prioriza con CVSS, EPSS, KEV y alcanzabilidad ([sca-priorizacion.md](sca-priorizacion.md)). |
| Trivy (licencias del SBOM) | `sca` | Licencia en categoría forbidden | restricted, reciprocal (GPL/LGPL) y unknown (revisión manual) | Una licencia prohibida impide distribuir el artefacto; las demás requieren análisis legal, no un bloqueo automático. |
| Trivy config | `iac` | Misconfiguraciones HIGH o CRITICAL en `infra/` | MEDIUM y LOW | Son las que exponen el contenedor (root, privilegios, puertos). |
| Checkov | `iac` | Cualquier check fallido en `infra/Dockerfile` | — | El Dockerfile endurecido debe cumplir todos los checks; una excepción se documenta con su ID. |
| KICS | `iac` | Hallazgos MEDIUM o superiores (Dockerfile y compose) | LOW e INFO | Segundo motor para IaC con un umbral más estricto que Trivy. |
| Trivy image | `iac` | Vulnerabilidades HIGH o CRITICAL con parche en paquetes del sistema operativo, y secretos en las capas | Sin parche (`--ignore-unfixed`); librerías Java (las controla `sca`) | Solo se bloquea lo que el equipo puede corregir actualizando la imagen base. |
| ZAP 2.17.0 baseline | `dast` | Cualquier regla marcada FAIL en [`.zap/rules.tsv`](../.zap/rules.tsv) (11 reglas) | 48 reglas WARN; 8 IGNORE | FAIL agrupa fallas graves que hoy no existen en el contenedor (cookie sin HttpOnly, JS vulnerable, CORS abierto, divulgación de código o errores). Las WARN son hallazgos conocidos que se gestionan por remediación. Las IGNORE no aplican (HSTS y cookie Secure sin TLS) o son informativas. |
| Maven + Docker | `build` | Falla de compilación o de construcción de la imagen | — | Sin artefacto no se pueden ejecutar `iac` ni `dast`. |
| Dependency-Track / DefectDojo | `publicacion` | No bloquea por hallazgos | — | Centraliza y gestiona hallazgos. Solo publica si los secrets están configurados; sin ellos, sube los reportes consolidados como artefacto. |

## 4. Evidencia de que los gates bloquean

| Gate | Prueba | Evidencia |
|---|---|---|
| `dast` | En una rama temporal se marcó la regla 10020 como FAIL: el job terminó con `FAIL-NEW: 1` y código 1 (run 46175544031) | [dast-05](dast/capturas/dast-05-gate-falla-regla-10020.png), [pipeline-03](pipeline/capturas/pipeline-03-run-dast-bloqueado.png) |
| `sast` | PR de demostración #35: una SQL injection nueva hace fallar el gate diff-aware con 3 hallazgos ERROR (uno de la regla propia `webgoat-sqli-concatenacion-statement`); `build`, `iac` y `dast` quedan *skipped*. En un PR limpio pasa (0 nuevos) | [pipeline-10](pipeline/capturas/pipeline-10-demo-sast-bloquea.png), [pipeline-05](pipeline/capturas/pipeline-05-sast-diff-aware-verde.png) |
| `sca` | Falla con Critical no aceptado (XStream y Tomcat antes de #17 y #23) | [pipeline-04](pipeline/capturas/pipeline-04-pr-build-dast-checks.png) |

## 5. Protección de la rama `main`

Configurada por el administrador del repositorio según esta política.

| Regla | Configuración |
|---|---|
| Pull request obligatorio | Sí, nadie sube directo a `main` |
| Aprobaciones requeridas | 2, de integrantes distintos al autor; se descartan al subir commits nuevos |
| Checks obligatorios | `secretos`, `sast`, `sca`, `build`, `iac`, `dast`, `publicacion` |
| Rama actualizada antes del merge | Sí (un PR desactualizado queda `BEHIND` y no se puede mergear) |
| Bypass | **No permitido**, ni siquiera para administradores |

![Pull request y 2 aprobaciones obligatorias](pipeline/capturas/pipeline-07-proteccion-rama-pr-aprobaciones.jpeg)

![Los 7 checks obligatorios](pipeline/capturas/pipeline-08-proteccion-rama-7-checks.jpeg)

![Sin bypass](pipeline/capturas/pipeline-09-proteccion-rama-sin-bypass.jpeg)

**Comprobación:** después de activarla, los PRs #34 y #36 quedaron `BEHIND` al mergearse otros PRs, y GitHub no permitió mergearlos hasta actualizarlos y volver a pasar los 7 checks.

## 6. Proceso de excepción

Una excepción nunca se hace desactivando el gate. Se hace con el mecanismo propio de cada herramienta, siempre en un PR con justificación y la aprobación de otro integrante, y se registra en `security/remediacion.md`.

| Herramienta | Mecanismo | Requisito |
|---|---|---|
| Grype | Declaración VEX ([`security/vex/`](vex/)) con estado `not_affected` y justificación, o excepción acotada a paquete + versión en `security/vex/grype-excepciones.yaml` | Nunca por CVE global ni por severidad |
| Semgrep | `// nosemgrep: <regla>` en la línea, con un comentario del motivo | Solo para falsos positivos verificados |
| gitleaks | Huella en `.gitleaksignore` | Solo para valores de prueba que no sean secretos reales |
| ZAP | Cambiar la regla de FAIL a WARN o IGNORE en `.zap/rules.tsv` | Justificación en el PR y en [dast-analisis.md](dast/dast-analisis.md) |
| Checkov / KICS / Trivy | Supresión inline con el ID del check | Justificación en `security/iac/README.md` |

### Excepciones vigentes

| Excepción | Herramienta | Motivo |
|---|---|---|
| XStream 1.4.5 | Grype (VEX y excepción paquete+versión) | Exigido por la lección de deserialización; marcado `do not update` en `pom.xml` |
| Vulnerabilidades intencionales de las lecciones (SQLi, XSS, XXE, etc.) | Semgrep | Preexistentes; no bloquean gracias a diff-aware y siguen visibles en `semgrep-completo.sarif` |
| CSRF deshabilitado y cookie sin `SameSite` (10202, 10054) | ZAP (WARN) | Las lecciones de CSRF y WebWolf dependen de ello |
| HSTS y cookie `Secure` (10035, 10011) | ZAP (IGNORE) | El entorno local y el de CI usan HTTP sin TLS |

## 7. Merges con bypass antes de la política

Antes del 30-nov-2026, `sast` y `sca` fallaban en todos los PRs por hallazgos preexistentes. Para no bloquear al equipo, el administrador (Pablo Siquinajay) mergeó con bypass los siguientes PRs, que corregían justamente esa situación:

| PR | Fecha | Checks en rojo | Motivo |
|---|---|---|---|
| #13 | 28-nov | `sast`, `sca` | P0: reparar el YAML del workflow |
| #14 | 29-nov | `sast`, `sca` | Jobs `build` y `dast` |
| #15 | 29-nov | `sca` | Gate SAST diff-aware |

Con el SAST diff-aware (#15) y el VEX en Grype (#17 + #23), los 7 checks pueden ser obligatorios sin bypass.