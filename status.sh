#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
TARGET_DIR="${1:-$DIR/searxng}"
TARGET_DIR="$(realpath -m "$TARGET_DIR")"
TARGET="$TARGET_DIR/venv/bin/python $TARGET_DIR/searx/webapp.py"

echo "Katalog: $TARGET_DIR"

if [ ! -d "$TARGET_DIR" ]; then
  echo "Stan:    nie zainstalowano (brak katalogu)"
  exit 0
fi

if [ ! -x "$TARGET_DIR/start.sh" ]; then
  echo "Stan:    katalog istnieje, ale brak $TARGET_DIR/start.sh"
  exit 1
fi

PORT="?"
SETTINGS="$TARGET_DIR/settings.yml"
if [ -f "$SETTINGS" ]; then
  PORT_FOUND="$(grep -E '^[[:space:]]*port:[[:space:]]*[0-9]+' "$SETTINGS" | head -n1 | sed -E 's/.*port:[[:space:]]*([0-9]+).*/\1/' || true)"
  if [ -n "$PORT_FOUND" ]; then
    PORT="$PORT_FOUND"
  fi
fi

PIDS="$(pgrep -f "$TARGET" || true)"
if [ -n "$PIDS" ]; then
  echo "Stan:    działa"
  echo "PID:     $PIDS"
else
  echo "Stan:    zatrzymany"
fi

echo "Port:    $PORT"
if [ "$PORT" != "?" ]; then
  URL="http://127.0.0.1:${PORT}"
  echo "URL:     $URL"
  if command -v curl >/dev/null 2>&1; then
    HTTP_CODE="$(curl -s -o /dev/null -m 5 -w '%{http_code}' "$URL/" 2>/dev/null || true)"
    if [ -n "$HTTP_CODE" ] && [ "$HTTP_CODE" != "000" ]; then
      echo "HTTP:    $HTTP_CODE (odpowiada)"
    else
      echo "HTTP:    brak odpowiedzi (timeout/błąd)"
    fi
  fi
fi
echo "Config:  $SETTINGS"
