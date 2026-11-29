# Guion de defensa — Pablo Siquinajay

> Documento interno de preparación. No forma parte del PDF ni del repositorio de la aplicación; se
> usa para ensayar la defensa del **miércoles 2 de diciembre de 2026** (10–12 minutos de demo y
> preguntas). Todos los integrantes deben poder explicar cualquier parte.

## 1. Reparto y tiempos

| Tramo | Presenta | Duración |
|---|---|---:|
| Contexto, diseño, modelo de amenazas y trazabilidad | Pablo Siquinajay | 4 min |
| Pipeline en vivo, gate que falla y protección de rama | Ana Lopez | 4 min |
| SBOM/Dependency-Track, VEX, IaC antes/después, DefectDojo y una remediación | Christian Sosa | 3 min |
| Plan de pentest y madurez antes/después | Pablo y Christian | 2 min |

## 2. Tramo de Pablo: contexto, diseño y amenazas (4 min)

**Guion**

1. **Contexto (30 s).** "Es un fork académico de WebGoat, intencionalmente vulnerable. El objetivo
   no era arreglar las lecciones, sino demostrar el proceso SSDLC: diseño, amenazas, pipeline con
   gates, remediación y plan de pentest. Medimos la madurez antes: 6 de 45 en SAMM."
2. **Diseño (60 s).** Abrir `security/diseño/arquitectura.md` y `dfd.md`. Señalar: monolito modular,
   dos contextos en una JVM, HSQLDB embebida y **cinco límites de confianza** (navegador, WebGoat,
   WebWolf, almacenes y contenedor). "Los IDs `P1–P7`, `S1–S3`, `TB0–TB4` y `F1–F14` se reutilizan en
   el modelo de amenazas, por eso la trazabilidad es verificable y no una lista suelta."
3. **Modelo de amenazas (90 s).** Abrir Threat Dragon con
   `security/threat-model/webgoat-threat-model.json`. Mostrar los límites como cajas, los procesos y
   los almacenes. Seleccionar **P7** y abrir **T-10**: "El actuator exponía `env` y `configprops` sin
   autenticación; se mitigó dejando solo `health` y sin detalles, que es lo que consume el readiness
   del job DAST. Está trazado a ASVS V14.5.1 y V4.1.1."
4. **Trazabilidad (45 s).** Abrir `security/threat-model/amenazas.md`. Mostrar la tabla: 16 amenazas,
   al menos una por categoría STRIDE, todas con impacto, probabilidad, prioridad, mitigación, ASVS y
   control. "Los siete jobs cubren al menos una amenaza; las que no se automatizan se cubren con
   revisión manual. Ninguna queda sin control."
5. **Excepciones (30 s).** "T-04 y T-11 son intencionales: la SQLi de las lecciones y la exfiltración
   del Request Catcher. Se aceptan con VEX y se contiene su alcance; corregirlas rompería la
   formación."

**Pregunta que debes poder responder:** ¿por qué hay 16 y no 12? Porque la rúbrica pide mínimo 12;
16 permiten cubrir todas las categorías y priorizar contenedor, autenticación, WebWolf, actuator y
cadena de suministro sin depender de una sola amenaza por categoría.

## 3. Tramo de Pablo y Christian: pentest y madurez (2 min)

1. **Plan de pentest (60 s).** Abrir `security/pentest-plan.md`. "Se entrega planificado, no
   ejecutado. Alcance: solo nuestra instancia en loopback. Metodología WSTG v4.2; 13 casos derivados
   de las amenazas de prioridad alta: PT-01 a PT-08 cubren T-01, T-02, T-03, T-06, T-09, T-10 y T-15.
   Reglas de enfrentamiento con límites de abuso, evidencia anonimizada y restauración del entorno."
2. **Madurez (60 s, con Christian).** Mostrar la tabla antes/después de `security/madurez-final.md`.
   "Pasamos de 6/45 a [valor final], con evidencia enlazable por práctica. Lo que no subió se justifica:
   por ejemplo, TLS no aplica en el laboratorio local."

## 4. Preguntas previsibles y respuestas cortas

| Pregunta | Respuesta |
|---|---|
| ¿Por qué no corrigen SQLi/XSS/IDOR? | Son el objetivo didáctico de WebGoat; `AGENTS.md` lo prohíbe. Se documentan como excepción con VEX y se contiene el alcance. |
| ¿Cómo demuestran que un gate es real? | Ana introduce un hallazgo a propósito en un PR de demo, el job falla, se revierte y el PR queda en verde. Sin `|| true` ni `continue-on-error`. |
| ¿Diferencia SAST, SCA y DAST? | SAST analiza el código propio; SCA analiza dependencias y SBOM; DAST prueba la aplicación en ejecución. |
| ¿Qué es VEX y para qué lo usan? | Declaración de explotabilidad: indica si una vulnerabilidad de dependencia aplica a nuestro producto; permite que Grype no bloquee por XStream, marcado `do not update`. |
| ¿Por qué el actuator solo con `health` no rompe la lección? | La lección `securitymisconfiguration` usa endpoints simulados (`/SecurityMisconfiguration/task3/actuator/env`) y un formulario de configuración; no depende del actuator real. Lo verificamos con las pruebas de la lección. |
| ¿Por qué WebWolf tenía una propiedad ignorada? | Spring Boot 4 movió `server.error.*` a `spring.web.error.*`; la clave antigua se ignora. Se corrigió la clave y se fijó `never`. |
| ¿Qué pasa si falla la red en la demo? | Hay capturas y artefactos descargados: JSON del modelo, reportes ZAP, capturas de DefectDojo y de la protección de rama. |
| ¿Cómo priorizan vulnerabilidades? | CVSS + EPSS + CISA KEV + alcanzabilidad; el caso XStream está documentado con VEX. |

## 5. Checklist previo a la clase

- [ ] Threat Dragon instalado y el JSON importado **sin advertencias**; una amenaza abierta de antemano.
- [ ] `security/threat-model/amenazas.md` y `security/pentest-plan.md` abiertos en pestañas.
- [ ] Tabla de madurez final disponible (aunque la presente Christian).
- [ ] Capturas de respaldo en una carpeta local: modelo, reportes, PRs y rama protegida.
- [ ] Ensayo completo el martes 1, con una pregunta cruzada por integrante.
- [ ] Verificar que la demo no muestra credenciales reales ni datos personales.

## 6. Frases de cierre sugeridas

- "El resultado no es una aplicación sin vulnerabilidades: es un proceso que las descubre, las
  prioriza, las corrige cuando corresponde y documenta las que son intencionales."
- "Cada amenaza tiene un dueño, un requisito y un control; cada control tiene evidencia en el
  repositorio."
