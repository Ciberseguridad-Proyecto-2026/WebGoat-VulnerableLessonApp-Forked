# Madurez final del proceso de seguridad: OWASP SAMM v2 (Fase 8)

| Campo | Valor |
|---|---|
| Proyecto | Desarrollo seguro de una aplicación (SSDLC): OWASP WebGoat |
| Responsable | Christian Sosa (la Fase 0 la hizo Pablo Siquinajay) |
| Línea base | [`madurez-inicial.md`](madurez-inicial.md), 18-nov-2026: **6/45** |
| Fecha de esta evaluación | 29-nov-2026 (borrador; se cierra en el congelamiento del 1-dic a las 18:00) |
| Método | Misma tabla, misma escala (0 a 3) y mismas 15 prácticas que la Fase 0, para que la comparación no tenga sesgo. Cada nivel se respalda con evidencia enlazable del repositorio |

> **Estado de la evidencia.** Algunas prácticas dependen de entregables que todavía no están en `main`: el modelo de amenazas y el plan de pentest de Pablo Siquinajay, y la política de bloqueo y el DAST autenticado de Ana Lopez. Esas filas se puntúan con lo que existe **hoy** y se indica la columna *al congelamiento* para cuando se mergeen. Antes del 1-dic a las 18:00 hay que confirmar cada fila contra `main`.

## 1. Evaluación antes y después de las 15 prácticas

| Función | Práctica | Antes | Hoy | Al congelamiento | Evidencia (después) |
|---|---|:---:|:---:|:---:|---|
| Gobernanza | Estrategia y métricas (SM) | 0 | **1** | 1 | Objetivos de madurez y su medición antes/después ([`madurez-inicial.md`](madurez-inicial.md), este documento). Métricas por etapa en el *step summary* del pipeline y en DefectDojo |
| Gobernanza | Política y cumplimiento (PC) | 1 | **2** | 2 | Política de licencias con umbral ([`sbom/trivy-licencias.yaml`](sbom/trivy-licencias.yaml)), proceso de excepciones con vencimiento ([`remediacion.md`](remediacion.md#3-excepciones)), protección de rama. Falta [`politica-de-bloqueo.md`](politica-de-bloqueo.md) (Ana Lopez) |
| Gobernanza | Educación y guía (EG) | 0 | **1** | 1 | `AGENTS.md` (reglas de contribución segura), guías de reproducción en [`iac/README.md`](iac/README.md) y [`defectdojo/README.md`](defectdojo/README.md), preguntas de defensa en [`reporte-estudiante-c.md`](reporte-estudiante-c.md) |
| Diseño | Evaluación de amenazas (TA) | 0 | **1** | 2 | Hoy: DFD con límites de confianza ([`diseño/dfd.md`](diseño/dfd.md)). Al mergear: modelo STRIDE en Threat Dragon con 12 o más amenazas (`threat-model/`, Pablo Siquinajay) |
| Diseño | Requisitos de seguridad (SR) | 0 | **2** | 2 | Requisitos ASVS con criterios verificables ([`diseño/requisitos-asvs.md`](diseño/requisitos-asvs.md)) y trazados a jobs del pipeline (matriz en `threat-model/amenazas.md`) |
| Diseño | Arquitectura segura (SA) | 0 | **1** | 1 | Arquitectura documentada ([`diseño/arquitectura.md`](diseño/arquitectura.md)) y patrón de despliegue endurecido reutilizable ([`infra/`](../infra/)) |
| Implementación | Construcción segura (SB) | 1 | **2** | 2 | Pipeline de 7 etapas con gates; acciones fijadas por SHA; binarios con checksum SHA-256; SBOM CycloneDX en cada PR; Dependabot para Maven, Actions y Docker |
| Implementación | Despliegue seguro (SD) | 1 | **2** | 2 | Imagen base fijada por digest, UID 10001, sin herramientas, `read_only`, `cap_drop: ALL`, solo `127.0.0.1`; job `iac` con Trivy, Checkov y KICS. CVEs del SO: 242 → 4 ([`iac/README.md`](iac/README.md)) |
| Implementación | Gestión de defectos (DM) | 0 | **2** | 2 | DefectDojo con un test por herramienta, deduplicación, cierre automático al reimportar (CVE-2025-48924) y riesgo aceptado con vencimiento (XStream) ([`defectdojo/README.md`](defectdojo/README.md), [`remediacion.md`](remediacion.md)) |
| Verificación | Evaluación de arquitectura (AA) | 0 | **1** | 2 | Hoy: revisión de la arquitectura y del despliegue frente a ASVS. Al mergear: validación de la arquitectura contra el modelo de amenazas y la matriz de trazabilidad |
| Verificación | Pruebas guiadas por requisitos (RT) | 1 | **1** | 2 | Hoy: 47 pruebas REST corridas contra el contenedor endurecido. Al mergear: escaneo ZAP autenticado y plan de pentest con casos WSTG derivados de las amenazas ([`pentest-plan.md`](pentest-plan.md)) |
| Verificación | Pruebas de seguridad (ST) | 0 | **2** | 2 | SAST (Semgrep diff-aware y reglas propias), SCA (Grype con VEX y licencias), IaC, imagen y DAST (ZAP baseline) automáticos en cada PR a `main`, con gates reales |
| Operaciones | Gestión de incidentes (IM) | 0 | **0** | 0 | Sin evidencia: no hay procedimiento de respuesta ni contacto. Ver §4 |
| Operaciones | Gestión de entornos (EM) | 1 | **2** | 2 | Despliegue declarativo y versionado (`infra/docker-compose.yml`), escaneado en cada PR. Dependabot `docker` mantiene el digest base. Herramientas locales (Dependency-Track, DefectDojo) con versión fija |
| Operaciones | Gestión operativa (OM) | 1 | **1** | 1 | Healthcheck que funciona (antes siempre `unhealthy`), logs rotados, límites de CPU, memoria y procesos. Sin respaldos ni retención definidos |

## 2. Resumen por función

| Función | Antes (Fase 0) | Hoy (29-nov) | Al congelamiento | Objetivo (Fase 0) |
|---|:---:|:---:|:---:|:---:|
| Gobernanza | 1 / 9 | 4 / 9 | 4 / 9 | 4 / 9 |
| Diseño | 0 / 9 | 4 / 9 | 5 / 9 | 5 / 9 |
| Implementación | 2 / 9 | 6 / 9 | 6 / 9 | 5 / 9 |
| Verificación | 1 / 9 | 4 / 9 | 6 / 9 | 5 / 9 |
| Operaciones | 2 / 9 | 3 / 9 | 3 / 9 | 4 / 9 |
| **Total** | **6 / 45** | **21 / 45** | **24 / 45** | **23 / 45** |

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

- **De 6 a 21 puntos con la evidencia de hoy, y 24 al mergear lo pendiente.** El objetivo de la Fase 0 era 23.
- **Implementación** es la función que más subió (2 → 6) y supera su objetivo. Concentra el trabajo automatizado: pipeline con gates, SBOM, IaC endurecida y gestión de defectos en DefectDojo.
- **Verificación** pasa de 1 a 4 hoy, y a 6 con el modelo de amenazas, el DAST autenticado y el plan de pentest.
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
