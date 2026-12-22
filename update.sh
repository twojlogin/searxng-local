#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
TARGET_DIR="${1:-$DIR/searxng}"
TARGET_DIR="$(realpath -m "$TARGET_DIR")"

if [ ! -d "$TARGET_DIR/.git" ]; then
  echo "Brak repozytorium git w: $TARGET_DIR"
  echo "Najpierw uruchom: $DIR/install_searxng.sh \"$TARGET_DIR\""
  exit 1
fi

if [ ! -x "$TARGET_DIR/venv/bin/pip" ]; then
  echo "Brak venv w: $TARGET_DIR/venv"
  exit 1
fi

echo "[1/3] Aktualizacja kodu SearXNG (ff-only)"
git -C "$TARGET_DIR" pull --ff-only

echo "[2/3] Aktualizacja zależności"
"$TARGET_DIR/venv/bin/pip" install --upgrade pip setuptools wheel
"$TARGET_DIR/venv/bin/pip" install -r "$TARGET_DIR/requirements.txt"

echo "[3/3] Reinstalacja pakietu (editable)"
"$TARGET_DIR/venv/bin/pip" install -e "$TARGET_DIR" --no-build-isolation

echo "Gotowe. Jeśli SearXNG działa, zrób restart: $DIR/stop.sh \"$TARGET_DIR\" && $DIR/start.sh \"$TARGET_DIR\""
