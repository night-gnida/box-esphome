#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

NAME="${1:-grow-relay}"

docker compose pull esphome >/dev/null 2>&1 || true
docker compose run --rm esphome config "${NAME}.yaml"
docker compose run --rm esphome compile "${NAME}.yaml"

BIN=".pio/build/${NAME}/firmware.factory.bin"
echo
echo "=== Готово. Factory-образ: ${BIN}"
ls -lh "${BIN}"
echo
echo "Прошивка по USB (плата воткнута в сервер):"
echo "  docker compose run --rm esphome upload ${NAME}.yaml --device /dev/ttyACM0"
echo "Прошивка по сети (после первого флеша):"
echo "  docker compose run --rm esphome upload ${NAME}.yaml --device ${NAME}.local"
echo "Логи:"
echo "  docker compose run --rm esphome logs ${NAME}.yaml --device ${NAME}.local"
