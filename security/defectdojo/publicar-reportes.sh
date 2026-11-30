#!/usr/bin/env bash
# Publica los reportes del pipeline en Dependency-Track y DefectDojo.
# Responsable: Christian Sosa
#
# Lo usa el job "publicacion" de .github/workflows/devsecops.yml y sirve igual en local
# para la demo (Linux, macOS o Git Bash en Windows):
#
#   bash security/defectdojo/publicar-reportes.sh <carpeta-con-reportes>
#
# La carpeta puede ser el artefacto "reportes-devsecops" descargado de GitHub Actions
# (descomprimido) o cualquier carpeta con los archivos de abajo. Se buscan por nombre
# en cualquier subcarpeta.
#
# Variables de entorno (nunca se escriben en el repositorio):
#   DTRACK_URL, DTRACK_API_KEY          Dependency-Track (p. ej. http://127.0.0.1:8081)
#   DTRACK_PROJECT   (OWASP-WebGoat)    DTRACK_VERSION (version del pom.xml)
#   DEFECTDOJO_URL, DEFECTDOJO_TOKEN    DefectDojo (p. ej. http://127.0.0.1:8080)
#   DD_PRODUCT_TYPE  (SSDLC)            DD_PRODUCT (OWASP WebGoat)
#   DD_ENGAGEMENT    (Demo local)       DD_BRANCH, DD_COMMIT, DD_BUILD_ID (opcionales)
#
# Si faltan las variables de una herramienta, esa parte se omite con un aviso y el script
# termina bien. Si estan configuradas y la subida falla, el script falla.

set -euo pipefail

REPORTES="${1:-}"
if [ -z "${REPORTES}" ] || [ ! -d "${REPORTES}" ]; then
  echo "Uso: $0 <carpeta-con-reportes>" >&2
  exit 2
fi

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VEX_CDX="${RAIZ}/security/vex/vex-webgoat.cdx.json"

DTRACK_PROJECT="${DTRACK_PROJECT:-OWASP-WebGoat}"
if [ -z "${DTRACK_VERSION:-}" ]; then
  DTRACK_VERSION="$(sed -n 's:.*<version>\(.*-SNAPSHOT\)</version>.*:\1:p' "${RAIZ}/pom.xml" | head -n 1)"
  DTRACK_VERSION="${DTRACK_VERSION:-main}"
fi
DD_PRODUCT_TYPE="${DD_PRODUCT_TYPE:-SSDLC}"
DD_PRODUCT="${DD_PRODUCT:-OWASP WebGoat}"
DD_ENGAGEMENT="${DD_ENGAGEMENT:-Demo local}"

aviso() { if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::notice::$*"; else echo "AVISO: $*"; fi; }

# Primer archivo con ese nombre dentro de la carpeta de reportes (vacio si no existe).
buscar() { find "${REPORTES}" -type f -name "$1" 2>/dev/null | sort | head -n 1; }

# ---------------------------------------------------------------------------
# Dependency-Track: SBOM y, cuando termina de procesarse, el VEX
# ---------------------------------------------------------------------------
publicar_dtrack() {
  local sbom token i procesando
  if [ -z "${DTRACK_URL:-}" ] || [ -z "${DTRACK_API_KEY:-}" ]; then
    aviso "DTRACK_URL / DTRACK_API_KEY no configurados: se omite la publicacion en Dependency-Track."
    return 0
  fi
  sbom="$(buscar 'sbom.cdx.json')"
  if [ -z "${sbom}" ]; then
    aviso "No se encontro sbom.cdx.json en ${REPORTES}: se omite Dependency-Track."
    return 0
  fi

  echo "Dependency-Track: subiendo ${sbom} a ${DTRACK_PROJECT} ${DTRACK_VERSION}"
  token="$(curl -sS --fail-with-body -X POST "${DTRACK_URL%/}/api/v1/bom" \
    -H "X-Api-Key: ${DTRACK_API_KEY}" \
    -F "autoCreate=true" \
    -F "projectName=${DTRACK_PROJECT}" \
    -F "projectVersion=${DTRACK_VERSION}" \
    -F "bom=@${sbom}" | jq -r '.token')"
  echo "Dependency-Track: SBOM aceptado (token ${token})"

  # El VEX se aplica sobre los hallazgos del proyecto: hay que esperar a que el SBOM
  # termine de procesarse (maximo 3 minutos).
  for i in $(seq 1 36); do
    procesando="$(curl -sS --fail-with-body "${DTRACK_URL%/}/api/v1/event/token/${token}" \
      -H "X-Api-Key: ${DTRACK_API_KEY}" | jq -r '.processing')"
    [ "${procesando}" = "false" ] && break
    sleep 5
  done

  if [ -f "${VEX_CDX}" ]; then
    curl -sS --fail-with-body -o /dev/null -X POST "${DTRACK_URL%/}/api/v1/vex" \
      -H "X-Api-Key: ${DTRACK_API_KEY}" \
      -F "projectName=${DTRACK_PROJECT}" \
      -F "projectVersion=${DTRACK_VERSION}" \
      -F "vex=@${VEX_CDX}"
    echo "Dependency-Track: VEX aplicado (${VEX_CDX#"${RAIZ}/"})"
  fi
}

# ---------------------------------------------------------------------------
# DefectDojo: un "test" por herramienta dentro del mismo engagement.
# Se usa reimport-scan: la primera vez crea el contexto (tipo de producto, producto,
# engagement y test) y las siguientes actualiza el test y cierra lo que ya no aparece.
# ---------------------------------------------------------------------------
importar_dd() {
  local archivo="$1" tipo="$2" titulo="$3" extra=()
  if [ -z "${archivo}" ]; then
    aviso "DefectDojo: no hay reporte para \"${titulo}\"; se omite."
    return 0
  fi
  [ -n "${DD_BRANCH:-}" ] && extra+=(-F "branch_tag=${DD_BRANCH}")
  [ -n "${DD_COMMIT:-}" ] && extra+=(-F "commit_hash=${DD_COMMIT}")
  [ -n "${DD_BUILD_ID:-}" ] && extra+=(-F "build_id=${DD_BUILD_ID}")

  curl -sS --fail-with-body -X POST "${DEFECTDOJO_URL%/}/api/v2/reimport-scan/" \
    -H "Authorization: Token ${DEFECTDOJO_TOKEN}" \
    -F "scan_type=${tipo}" \
    -F "file=@${archivo}" \
    -F "product_type_name=${DD_PRODUCT_TYPE}" \
    -F "product_name=${DD_PRODUCT}" \
    -F "engagement_name=${DD_ENGAGEMENT}" \
    -F "test_title=${titulo}" \
    -F "auto_create_context=true" \
    -F "deduplication_on_engagement=true" \
    -F "close_old_findings=true" \
    -F "active=true" \
    -F "verified=false" \
    -F "minimum_severity=Info" \
    ${extra[@]+"${extra[@]}"} |
    jq -r --arg t "${titulo}" '"DefectDojo: \($t) -> test \(.test_id // .test), \(.statistics.after.total.total // "?") hallazgos"'
}

publicar_defectdojo() {
  if [ -z "${DEFECTDOJO_URL:-}" ] || [ -z "${DEFECTDOJO_TOKEN:-}" ]; then
    aviso "DEFECTDOJO_URL / DEFECTDOJO_TOKEN no configurados: se omite la importacion en DefectDojo."
    return 0
  fi
  echo "DefectDojo: producto \"${DD_PRODUCT}\", engagement \"${DD_ENGAGEMENT}\""

  # Escaneos completos (no los del gate): DefectDojo es el registro de todos los hallazgos,
  # incluidos los intencionales de las lecciones, que se marcan como riesgo aceptado.
  local semgrep grype
  semgrep="$(buscar 'semgrep-completo.sarif')"; [ -n "${semgrep}" ] || semgrep="$(buscar 'semgrep.sarif')"
  grype="$(buscar 'grype-completo.sarif')";     [ -n "${grype}" ]   || grype="$(buscar 'grype.sarif')"

  importar_dd "$(buscar 'gitleaks.sarif')"    "SARIF"        "Gitleaks (secretos)"
  importar_dd "${semgrep}"                    "SARIF"        "Semgrep (SAST)"
  importar_dd "${grype}"                      "SARIF"        "Grype (SCA)"
  importar_dd "$(buscar 'trivy-image.json')"  "Trivy Scan"   "Trivy image"
  importar_dd "$(buscar 'trivy-config.json')" "Trivy Scan"   "Trivy config (IaC)"
  importar_dd "$(buscar 'checkov.json')"      "Checkov Scan" "Checkov (IaC)"
  importar_dd "$(buscar 'kics.json')"         "KICS Scan"    "KICS (IaC)"
  importar_dd "$(buscar 'zap-baseline.xml')"  "ZAP Scan"     "ZAP baseline (DAST)"
}

publicar_dtrack
publicar_defectdojo
