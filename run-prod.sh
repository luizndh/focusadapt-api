#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [ ! -f ".env" ]; then
  echo "Erro: arquivo .env nao encontrado em $SCRIPT_DIR"
  echo "Copie .env.prod.example para .env e preencha as variaveis obrigatorias."
  exit 1
fi

set -a
# shellcheck disable=SC1091
source .env
set +a

export SPRING_PROFILES_ACTIVE="${SPRING_PROFILES_ACTIVE:-prod}"

if [ -z "${BADGE_ICONS_PATH:-}" ] || [ ! -d "${BADGE_ICONS_PATH}" ]; then
  export BADGE_ICONS_PATH="${SCRIPT_DIR}/badge-icons/"
fi

echo "Iniciando FocusAdapt API (perfil: ${SPRING_PROFILES_ACTIVE}, porta: ${PORT:-8080})..."
exec java \
  -XX:+UseContainerSupport \
  -XX:MaxRAMPercentage=75.0 \
  -XX:+UseG1GC \
  -jar "${SCRIPT_DIR}/app.jar"
