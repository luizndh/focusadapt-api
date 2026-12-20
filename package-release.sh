#!/usr/bin/env bash
set -euo pipefail

API_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIST_DIR="${API_DIR}/dist"
STAGING_DIR="${DIST_DIR}/focusadapt-api-release"
ZIP_PATH="${DIST_DIR}/focusadapt-api-release.zip"

cd "$API_DIR"

if [ "${1:-}" != "--skip-build" ]; then
  echo "==> Compilando FocusAdapt API (Maven package)..."
  chmod +x ./mvnw
  ./mvnw clean package -DskipTests
fi

JAR_FILE="$(find "${API_DIR}/target" -maxdepth 1 -name '*.jar' ! -name '*.original' | head -n 1)"
if [ -z "$JAR_FILE" ]; then
  echo "Erro: nenhum arquivo .jar executavel encontrado em target/."
  exit 1
fi

echo "==> Preparando diretorio de release em ${STAGING_DIR}..."
rm -rf "$STAGING_DIR" "$ZIP_PATH"
mkdir -p "$STAGING_DIR"

cp "$JAR_FILE" "${STAGING_DIR}/app.jar"
cp -r "${API_DIR}/badge-icons" "${STAGING_DIR}/badge-icons"
cp "${API_DIR}/.env.prod.example" "${STAGING_DIR}/.env.prod.example"
cp "${API_DIR}/compose.release.yaml" "${STAGING_DIR}/compose.yaml"
cp "${API_DIR}/run-prod.sh" "${STAGING_DIR}/run-prod.sh"
cp "${API_DIR}/run-prod.bat" "${STAGING_DIR}/run-prod.bat"
cp "${API_DIR}/DEPLOY.md" "${STAGING_DIR}/DEPLOY.md"
chmod +x "${STAGING_DIR}/run-prod.sh"

echo "==> Gerando arquivo ZIP em ${ZIP_PATH}..."
(cd "$STAGING_DIR" && zip -r "$ZIP_PATH" .)

echo "==> Pacote gerado com sucesso: ${ZIP_PATH}"
