#!/usr/bin/env bash
# Levanta DefectDojo en local para la demo (Christian Sosa).
# Uso: bash infra/defectdojo/levantar.sh [up|down|password]
#
# Descarga el compose oficial de la version fijada en una carpeta FUERA del repositorio
# (por defecto ~/.defectdojo-webgoat) y lo arranca con el override de esta carpeta.
set -euo pipefail

DD_VERSION="${DD_VERSION:-3.5.300}"
DD_DIR="${DD_DIR:-${HOME}/.defectdojo-webgoat}"
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

export DD_IMAGE_REGISTRY="${DD_IMAGE_REGISTRY:-docker.io}"
export DJANGO_VERSION="${DD_VERSION}-debian"
export NGINX_VERSION="${DD_VERSION}-alpine"
export DD_PORT="${DD_PORT:-8888}"

if [ ! -d "${DD_DIR}/.git" ]; then
  git clone --quiet --depth 1 --branch "${DD_VERSION}" \
    https://github.com/DefectDojo/django-DefectDojo "${DD_DIR}"
fi
cp "${AQUI}/docker-compose.override.yml" "${DD_DIR}/docker-compose.override.yml"
cd "${DD_DIR}"

case "${1:-up}" in
  up)
    docker compose up -d
    echo "DefectDojo ${DD_VERSION}: http://127.0.0.1:${DD_PORT} (usuario admin)."
    echo "La contrasena inicial aparece al terminar el initializer (1-3 min):"
    echo "  bash infra/defectdojo/levantar.sh password"
    ;;
  password)
    docker compose logs initializer 2>/dev/null | grep 'Admin password' | sed 's/.*Admin password: //'
    ;;
  down)
    docker compose down
    ;;
  *)
    echo "Uso: $0 [up|down|password]" >&2
    exit 2
    ;;
esac
