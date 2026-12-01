# Madurez final del proceso de seguridad: OWASP SAMM v2 (Fase 8)

| Campo | Valor |
|---|---|
| Proyecto | Desarrollo seguro de una aplicación (SSDLC): OWASP WebGoat |
| Responsable | Christian Sosa (la Fase 0 la hizo Pablo Siquinajay) |
| Línea base | [`madurez-inicial.md`](madurez-inicial.md), 18-nov-2026: **6/45** |
| Fecha de esta evaluación | 1-dic-2026 (versión de cierre, con todo lo mergeado hasta el 30-nov) |
| Método | Misma tabla, misma escala (0 a 3) y mismas 15 prácticas que la Fase 0, para que la comparación no tenga sesgo. Cada nivel se respalda con evidencia enlazable del repositorio |

> **Estado de la evidencia (1-dic).** Están en `main` el modelo de amenazas y el plan de pentest de Pablo Siquinajay; la política de bloqueo, el escaneo DAST autenticado y las correcciones R-09 y R-10 de Ana Lopez; y las 7 etapas del pipeline, todas obligatorias en la protección de rama. Queda pendiente el PR de configuración de Pablo Siquinajay (R-07 y R-08), que no cambia ningún nivel.

## 1. Evaluación antes y después de las 15 prácticas

| Función | Práctica | Antes | Hoy | Al congelamiento | Evidencia (después) |
|---|---|:---:|:---:|:---:|---|
| Gobernanza | Estrategia y métricas (SM) | 0 | **1** | 1 | Objetivos de madurez y su medición antes/después ([`madurez-inicial.md`](madurez-inicial.md), este documento). Métricas por etapa en el *step summary* del pipeline y en DefectDojo |
| Gobernanza | Política y cumplimiento (PC) | 1 | **2** | 2 | Política de bloqueo por herramienta con umbrales y proceso de excepción ([`politica-de-bloqueo.md`](politica-de-bloqueo.md)), política de licencias con umbral ([`sbom/trivy-licencias.yaml`](sbom/trivy-licencias.yaml)), excepciones con vencimiento ([`remediacion.md`](remediacion.md#3-excepciones)) y protección de rama con los 7 checks obligatorios y 2 aprobaciones |
| Gobernanza | Educación y guía (EG) | 0 | **1** | 1 | `AGENTS.md` (reglas de contribución segura), guías de reproducción en [`iac/README.md`](iac/README.md) y [`defectdojo/README.md`](defectdojo/README.md), preguntas de defensa en [`reporte-estudiante-c.md`](reporte-estudiante-c.md) |
| Diseño | Evaluación de amenazas (TA) | 0 | **2** | 2 | Modelo STRIDE con **16 amenazas** (al menos una por categoría) sobre el DFD de nivel 1, exportado de OWASP Threat Dragon ([`threat-model/webgoat-threat-model.json`](threat-model/webgoat-threat-model.json)), con impacto, probabilidad y prioridad ([`threat-model/amenazas.md`](threat-model/amenazas.md)) |
| Diseño | Requisitos de seguridad (SR) | 0 | **2** | 2 | Requisitos ASVS con criterios verificables ([`diseño/requisitos-asvs.md`](diseño/requisitos-asvs.md)) y trazados a jobs del pipeline (matriz en `threat-model/amenazas.md`) |
| Diseño | Arquitectura segura (SA) | 0 | **1** | 1 | Arquitectura documentada ([`diseño/arquitectura.md`](diseño/arquitectura.md)) y patrón de despliegue endurecido reutilizable ([`infra/`](../infra/)) |
| Implementación | Construcción segura (SB) | 1 | **2** | 2 | Pipeline de 7 etapas con gates; acciones fijadas por SHA; binarios con checksum SHA-256; SBOM CycloneDX en cada PR; Dependabot para Maven, Actions y Docker |
| Implementación | Despliegue seguro (SD) | 1 | **2** | 2 | Imagen base fijada por digest, UID 10001, sin herramientas, `read_only`, `cap_drop: ALL`, solo `127.0.0.1`; job `iac` con Trivy, Checkov y KICS. CVEs del SO: 242 → 4 ([`iac/README.md`](iac/README.md)) |
| Implementación | Gestión de defectos (DM) | 0 | **2** | 2 | DefectDojo con un test por herramienta, deduplicación, cierre automático al reimportar (CVE-2025-48924) y riesgo aceptado con vencimiento (XStream) ([`defectdojo/README.md`](defectdojo/README.md), [`remediacion.md`](remediacion.md)) |
| Verificación | Evaluación de arquitectura (AA) | 0 | **2** | 2 | La arquitectura y el DFD se validaron contra el modelo de amenazas: la matriz de trazabilidad enlaza cada amenaza con su mitigación, su requisito ASVS y el control que la verifica (job del pipeline o revisión manual), sin amenazas sin control ([`threat-model/amenazas.md`](threat-model/amenazas.md)) |
| Verificación | Pruebas guiadas por requisitos (RT) | 1 | **2** | 2 | Escaneo ZAP **autenticado** ejecutado con Automation Framework ([`.zap/plan.yaml`](../.zap/plan.yaml)): 965 URLs, incluidos los endpoints REST de las lecciones, con un usuario de prueba creado para el escaneo ([`dast/dast-analisis.md`](dast/dast-analisis.md)). Además, pruebas que verifican requisitos concretos: `SecurityHeadersTest` (R-09), `shouldNotWriteOutsideTheUserDirectory` (R-10) y 47 pruebas REST contra el contenedor endurecido. El plan de pentest (19 casos WSTG) queda planificado |
| Verificación | Pruebas de seguridad (ST) | 0 | **2** | 2 | SAST (Semgrep diff-aware y reglas propias), SCA (Grype con VEX y licencias), IaC, imagen y DAST (ZAP baseline con reglas FAIL) automáticos en cada PR a `main`, con gates reales y obligatorios; además, full scan y escaneo autenticado en local |
| Operaciones | Gestión de incidentes (IM) | 0 | **0** | 0 | Sin evidencia: no hay procedimiento de respuesta ni contacto. Ver §4 |
| Operaciones | Gestión de entornos (EM) | 1 | **2** | 2 | Despliegue declarativo y versionado (`infra/docker-compose.yml`), escaneado en cada PR. Dependabot `docker` mantiene el digest base. Herramientas locales (Dependency-Track, DefectDojo) con versión fija |
| Operaciones | Gestión operativa (OM) | 1 | **1** | 1 | Healthcheck que funciona (antes siempre `unhealthy`), logs rotados, límites de CPU, memoria y procesos. Sin respaldos ni retención definidos |

## 2. Resumen por función

| Función | Antes (Fase 0) | Hoy (1-dic) | Al congelamiento | Objetivo (Fase 0) |
|---|:---:|:---:|:---:|:---:|
| Gobernanza | 1 / 9 | 4 / 9 | 4 / 9 | 4 / 9 |
| Diseño | 0 / 9 | 5 / 9 | 5 / 9 | 5 / 9 |
| Implementación | 2 / 9 | 6 / 9 | 6 / 9 | 5 / 9 |
| Verificación | 1 / 9 | 6 / 9 | 6 / 9 | 5 / 9 |
| Operaciones | 2 / 9 | 3 / 9 | 3 / 9 | 4 / 9 |
| **Total** | **6 / 45** | **24 / 45** | **24 / 45** | **23 / 45** |

```mermaid
xychart-beta
    title "OWASP SAMM por función (máximo 9)"
    x-axis ["Gobernanza", "Diseño", "Implementación", "Verificación", "Operaciones"]
    y-axis "Puntos" 0 --> 9
    bar [4, 5, 6, 6, 3]
    line [1, 0, 2, 1, 2]
    line [4, 5, 5, 5, 4]
```

*Barras: al congelamiento. Primera línea: antes (Fase 0). Segunda línea: objetivo fijado en la Fase 0.*

## 3. Lectura del resultado

- **De 6 a 24 puntos**, todos con evidencia en `main`. El objetivo de la Fase 0 era 23, así que se superó.
- **Implementación** es la función que más subió (2 → 6) y supera su objetivo. Concentra el trabajo automatizado: pipeline con gates, SBOM, IaC endurecida y gestión de defectos en DefectDojo.
- **Verificación** pasa de 1 a 6: modelo de amenazas con matriz de trazabilidad (AA), pruebas ejecutadas derivadas de requisitos, como el DAST autenticado y los tests de las remediaciones (RT), y gates automáticos en cada PR (ST). Supera su objetivo (5).
- **Operaciones** es la única función que queda **por debajo** del objetivo (3 de 4). Gestión de incidentes sigue en 0: el proyecto no definió quién responde ni cómo ante un incidente. Es una brecha real y se declara así en lugar de forzar el nivel.
- Ninguna práctica llega a nivel 3. Eso exigiría medir y mejorar el proceso a lo largo de varios ciclos, y este proyecto tuvo uno solo.

## 4. Próximos pasos (después de la entrega)

| Prioridad | Acción | Práctica |
|:---:|---|---|
| 1 | Playbook mínimo de incidentes: contacto, severidades, cómo revocar secretos y cómo retirar una imagen | IM |
| 2 | Registrar métricas por PR (hallazgos nuevos, tiempo hasta mitigar en DefectDojo) y revisarlas cada mes | SM, DM |
| 3 | Ejecutar el plan de pentest y convertir sus casos en pruebas automatizadas (ZAP autenticado en el pipeline) | RT, ST |
| 4 | Revisar el modelo de amenazas en cada cambio de arquitectura (checklist en la plantilla de PR) | TA, AA |
| 5 | Política de respaldo y retención para el volumen `webgoat-data` y los reportes | OM |

## 5. Cómo se calculó

1. Se reutilizó la tabla de [`madurez-inicial.md`](madurez-inicial.md) sin cambiar prácticas ni escala.
2. Cada práctica recibió el nivel más alto **con evidencia enlazable**. Si la evidencia estaba en una rama sin mergear, se anotó en la columna *Al congelamiento* y no en *Hoy*.
3. Las diferencias con el objetivo se justifican en §3. No se subió ningún nivel sin evidencia.
