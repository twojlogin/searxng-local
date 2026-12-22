#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
FOREGROUND=0
ARGS=()
for a in "$@"; do
  if [ "$a" = "--fg" ] || [ "$a" = "--foreground" ]; then
    FOREGROUND=1
  else
    ARGS+=("$a")
  fi
done

TARGET_DIR="${ARGS[0]:-$DIR/searxng}"
TARGET_DIR="$(realpath -m "$TARGET_DIR")"

if [ ! -x "$TARGET_DIR/start.sh" ]; then
  echo "Brak instalacji w: $TARGET_DIR"
  echo "Najpierw uruchom: $DIR/install_searxng.sh \"$TARGET_DIR\""
  exit 1
fi

TARGET="$TARGET_DIR/venv/bin/python $TARGET_DIR/searx/webapp.py"
if pgrep -f "$TARGET" >/dev/null 2>&1; then
  echo "SearXNG już działa."
  exec "$DIR/status.sh" "$TARGET_DIR"
fi

if [ "$FOREGROUND" = "1" ]; then
  exec "$TARGET_DIR/start.sh"
fi

LOG="${SEARXNG_LOG:-/tmp/searxng-local.log}"
: > "$LOG"
nohup bash "$TARGET_DIR/start.sh" >> "$LOG" 2>&1 &
sleep 2

if pgrep -f "$TARGET" >/dev/null 2>&1; then
  echo "SearXNG uruchomiony."
  "$DIR/status.sh" "$TARGET_DIR"
else
  echo "Nie udało się uruchomić. Log: $LOG"
  tail -20 "$LOG" || true
  exit 1
fi
