#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="${1:-$(pwd)/searxng}"
PORT="${2:-8888}"
TARGET_DIR="$(realpath -m "$TARGET_DIR")"

if ! [[ "$PORT" =~ ^[0-9]+$ ]] || [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then
    echo "Nieprawidłowy port: $PORT (oczekiwano liczby 1-65535)"
    exit 1
fi

for cmd in git python3; do
    command -v "$cmd" >/dev/null 2>&1 || { echo "Brakuje: $cmd (zainstaluj: sudo apt install git python3-venv)"; exit 1; }
done
python3 -m venv --help >/dev/null 2>&1 || { echo "Brakuje modułu venv (zainstaluj: sudo apt install python3-venv)"; exit 1; }

echo "[1/5] Pobieranie SearXNG do: $TARGET_DIR"
if [ -d "$TARGET_DIR/.git" ]; then
    echo " -> Repo już istnieje, pomijam klonowanie."
elif [ -e "$TARGET_DIR" ]; then
    echo "Katalog istnieje, ale nie jest repozytorium git: $TARGET_DIR"
    echo "Usuń go ręcznie albo podaj inny katalog docelowy."
    exit 1
else
    git clone --depth 1 https://github.com/searxng/searxng.git "$TARGET_DIR"
fi

cd "$TARGET_DIR"

echo "[2/5] Tworzenie venv i instalacja zależności"
python3 -m venv venv
./venv/bin/pip install --upgrade pip setuptools wheel
./venv/bin/pip install -r requirements.txt
./venv/bin/pip install -e . --no-build-isolation

echo "[3/5] Generowanie lokalnej konfiguracji"
touch "$TARGET_DIR/limiter.toml"

if [ -f "$TARGET_DIR/settings.yml" ]; then
    echo " -> settings.yml już istnieje, pomijam (nie nadpisuję)."
else
    SECRET_KEY="$(./venv/bin/python -c 'import secrets; print(secrets.token_hex(32))')"
    cat << EOF_CFG > "$TARGET_DIR/settings.yml"
use_default_settings: true

general:
  instance_name: "Local SearXNG"
  enable_metrics: false

server:
  port: ${PORT}
  bind_address: "127.0.0.1"
  secret_key: "${SECRET_KEY}"
  limiter: false
  image_proxy: true
  method: "POST"
  public_instance: false

search:
  safe_search: 0
  autocomplete: ""
  formats:
    - html
    - json

outgoing:
  request_timeout: 2.0
  max_request_timeout: 8.0

engines:
  - name: ahmia
    disabled: true
  - name: torch
    disabled: true
  - name: 500px
    disabled: true
  - name: 1x
    disabled: true
  - name: shopify stock
    disabled: true
  - name: stocksnap
    disabled: true
  - name: picjumbo
    disabled: true
EOF_CFG
    chmod 600 "$TARGET_DIR/settings.yml"
fi

echo "[4/5] Tworzenie start.sh"
cat << 'EOF_RUN' > "$TARGET_DIR/start.sh"
#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR"
export SEARXNG_SETTINGS_PATH="$DIR/settings.yml"
export GIT_CONFIG_COUNT=1
export GIT_CONFIG_KEY_0="safe.directory"
export GIT_CONFIG_VALUE_0="$DIR"
exec "$DIR/venv/bin/python" "$DIR/searx/webapp.py"
EOF_RUN

chmod +x "$TARGET_DIR/start.sh"

echo "[5/5] Gotowe!"
echo "Odpalenie: $TARGET_DIR/start.sh"
echo "Adres:     http://127.0.0.1:${PORT}"
