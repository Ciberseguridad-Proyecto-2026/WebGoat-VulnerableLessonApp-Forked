# DefectDojo: gestión centralizada de hallazgos (Fase 7)

**Responsable:** Christian Sosa
**Versión:** DefectDojo 3.5.300 en Docker, solo en `127.0.0.1`
**Fecha de la evidencia:** 29-nov-2026

DefectDojo reúne en un solo producto (`OWASP WebGoat`) los hallazgos de todas las etapas del pipeline. Allí se ven la deduplicación, el cierre automático cuando un hallazgo desaparece en el siguiente escaneo y las excepciones como riesgo aceptado.

## 1. Levantarlo en local

```bash
bash infra/defectdojo/levantar.sh            # clona la versión fijada fuera del repo y hace "docker compose up -d"
bash infra/defectdojo/levantar.sh password   # contraseña inicial de "admin" (cuando termine el initializer)
# Interfaz: http://127.0.0.1:8888  ·  Token API: perfil de admin → "API v2 Key"
bash infra/defectdojo/levantar.sh down
```

[`infra/defectdojo/docker-compose.override.yml`](../../infra/defectdojo/docker-compose.override.yml) publica nginx solo en `127.0.0.1:8888`, para no chocar con WebGoat (8080) ni con Dependency-Track (8080/8081). La contraseña y el token no se guardan en el repositorio.

## 2. Importar los reportes

El mismo script sirve para el job `publicacion` y para la demo local:

```bash
# 1) Descargar el artefacto "reportes-devsecops" de una ejecución del pipeline y descomprimirlo en ./reportes
# 2) Importar (Linux, macOS o Git Bash):
export DEFECTDOJO_URL=http://127.0.0.1:8888
export DEFECTDOJO_TOKEN=<token de la API v2>       # nunca en el repo
export DTRACK_URL=http://127.0.0.1:8081            # opcional: también sube SBOM + VEX
export DTRACK_API_KEY=<api key de Dependency-Track>
bash security/defectdojo/publicar-reportes.sh reportes
```

| Reporte (artefacto) | Tipo de escaneo en DefectDojo | Test |
|---|---|---|
| `gitleaks.sarif` | SARIF | Gitleaks (secretos) |
| `semgrep-completo.sarif` | SARIF | Semgrep (SAST) |
| `grype-completo.sarif` | SARIF | Grype (SCA) |
| `trivy-image.json` | Trivy Scan | Trivy image |
| `trivy-config.json` | Trivy Scan | Trivy config (IaC) |
| `checkov.json` | Checkov Scan | Checkov (IaC) |
| `kics.json` | KICS Scan | KICS (IaC) |
| `zap-baseline.xml` | ZAP Scan | ZAP baseline (DAST) |

Se usa `reimport-scan` con `auto_create_context` y `close_old_findings`. La primera vez crea el tipo de producto, el producto, el engagement y un test por herramienta. Después actualiza cada test y **cierra solo** los hallazgos que ya no aparecen.

En CI, el job `publicacion` hace lo mismo **solo si** existen los secrets `DEFECTDOJO_URL` / `DEFECTDOJO_TOKEN` (y `DTRACK_URL` / `DTRACK_API_KEY`). Como las dos herramientas corren en local, un runner de GitHub no las alcanza. Sin secrets, el job publica igualmente el artefacto consolidado `reportes-devsecops` y lo indica con un aviso.

## 3. Estado registrado (29-nov-2026)

Dos engagements en el producto `OWASP WebGoat`:

| Engagement | Tests | Hallazgos activos |
|---|---|---|
| **Línea base (antes del endurecimiento)** | Trivy image, Trivy config, Checkov y KICS sobre el `Dockerfile` original | 279 en Trivy image (242 del SO) y 4 en KICS |
| **Demo local** (estado actual) | Gitleaks, Semgrep, Trivy image, Trivy config, Checkov, KICS y ZAP baseline | 37 tras el triage (ver abajo) |

Detalle del engagement *Demo local*:

| Test | Herramienta / etapa | Total | Activos | Gestión |
|---|---|---:|---:|---|
| Gitleaks (secretos) | secretos | 0 | 0 | Rango de commits de la rama |
| Semgrep (SAST) | sast | 24 | 24 | 20 en lecciones (intencionales), 3 en pruebas de `src/it` y 1 en el contenedor (`DefaultUserInitializer`); los revisa Ana Lopez |
| Trivy image | sca / iac | 41 | 4 | **36 XStream como riesgo aceptado** (RA #1); **1 commons-lang3 mitigado** al reimportar; 4 del SO pendientes del nuevo digest base |
| KICS (IaC) | iac | 1 | 1 | INFO aceptado (volumen con nombre) |
| Trivy config / Checkov | iac | 0 | 0 | — |
| ZAP baseline (DAST) | dast | 8 | 8 | Cabeceras y CSRF: los triagea Ana Lopez (`security/dast/`) |

Los reportes se generaron en local con las mismas herramientas y versiones que el pipeline: Gitleaks 8.30.1, Semgrep 1.185.0 (solo las reglas propias de `.semgrep/`, porque el registro de Semgrep no era accesible desde el entorno de prueba), Trivy 0.76.2, Checkov 3.4.11, KICS 2.1.20 y ZAP 2.17.0 (mismo digest que el job `dast`). Grype no pudo descargar su base de datos en ese entorno; sus hallazgos entran desde el artefacto `grype-completo.sarif` del pipeline.

## 4. Capturas

| Evidencia | |
|---|---|
| Producto con los dos engagements | ![Producto](capturas/01-producto-webgoat.png) |
| Engagement *Demo local*: un test por herramienta | ![Engagement](capturas/02-engagement-demo-local.png) |
| Hallazgos activos del producto | ![Hallazgos](capturas/03-hallazgos-activos.png) |
| **CVE-2025-48924 (commons-lang3) mitigado** al reimportar la imagen corregida | ![Mitigado](capturas/04-commons-lang3-mitigado.png) |
| **Riesgo aceptado #1**: 36 CVEs de XStream 1.4.5 (lección), con vencimiento 30-jun-2027 | ![Riesgo aceptado](capturas/05-riesgo-aceptado-xstream.png) |
| Línea base antes del endurecimiento | ![Antes](capturas/06-linea-base-antes.png) |

## 5. Flujo de triage

1. **Nuevo hallazgo** (activo, sin verificar) → el responsable del dominio lo revisa: SAST y DAST, Ana Lopez; SCA e IaC, Christian Sosa; diseño y configuración, Pablo Siquinajay.
2. **Falso positivo** → se marca *False Positive* con la justificación.
3. **Intencional de una lección** → *Risk Accepted* con vencimiento, enlazado al VEX o a la excepción documentada en [`../remediacion.md`](../remediacion.md#3-excepciones).
4. **Real y corregible** → PR de remediación. Al reimportar el escaneo del PR mergeado, DefectDojo lo pasa a *Mitigated* solo, y se registra en [`../remediacion.md`](../remediacion.md).
