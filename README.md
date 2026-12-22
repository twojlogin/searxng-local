# Local SearXNG

Proste skrypty do lokalnej instalacji [SearXNG](https://github.com/searxng/searxng).

## Użycie

```bash
./install_searxng.sh [TARGET_DIR] [PORT]  # klonuje/instaluje, domyślnie ./searxng :8888
./start.sh [TARGET_DIR] [--fg]             # uruchamia w tle (domyślnie) lub na pierwszym planie (--fg)
./status.sh [TARGET_DIR]                   # pokazuje stan, PID, port, URL, odpowiedź HTTP
./stop.sh [TARGET_DIR]                     # zatrzymuje instancję
./update.sh [TARGET_DIR]                   # aktualizuje SearXNG (git pull + deps + reinstall), bez ruszania configu
./check_engines.py [--url ...] [--query ...]  # sprawdza, które włączone silniki odpowiadają / timeoutują
```

## Uwagi

- Domyślny adres: `http://127.0.0.1:8888` (tylko localhost).
- W konfiguracji jest włączony format `json` (`search.formats: [html, json]`) — wygodne do lokalnych skryptów OSINT lub podpięcia pod modele AI bez płatnego Search API.
- `secret_key` jest generowany dynamicznie przy tworzeniu `settings.yml` (`secrets.token_hex`) i nie jest nigdzie commitowany.
- Katalog `searxng/` jest ignorowany przez Git (`.gitignore`), bo zawiera sklonowane repo, venv i lokalny config.

## Opcjonalnie: autostart (tylko jeśli sam chcesz)

Domyślnie **nic nie uruchamia się automatycznie** — żadnego crona, żadnego systemd, żadnych usług w tle. Start/stop robisz ręcznie (`./start.sh` / `./stop.sh`).

Jeśli ktoś świadomie chce autostart (np. pod lokalny MCP), może sobie to dodać sam, np. przez `systemd --user`. To jest opcja opt-in, nie domyślna.

## Bezpieczeństwo i odpowiedzialność

To repo zawiera **proste skrypty do lokalnego uruchomienia SearXNG na własnej maszynie**. Nie jest to gotowa konfiguracja do wystawiania usługi publicznie.

- **Używaj lokalnie** (`bind_address: 127.0.0.1`). Nie wystawiaj na `0.0.0.0`/internet bez pełnej konfiguracji bezpieczeństwa (limiter, reverse proxy, TLS, auth, aktualizacje, hardening).
- **Nie commituj sekretów** (`secret_key`, tokeny, prywatne URL-e, dane lokalne). Sprawdź `git status` przed pushem.
- **Brak gwarancji.** Oprogramowanie jest dostarczone „tak jak jest” (AS IS), bez jakichkolwiek gwarancji. Używasz na własne ryzyko.
- **Odpowiedzialność użytkownika.** Autor/autorzy nie ponoszą odpowiedzialności za szkody, wycieki danych, przejęcia kont/usług, błędną konfigurację, użycie niezgodne z prawem ani inne problemy wynikające z użycia tego repo lub konfiguracji na jego podstawie.
- Przed publicznym wdrożeniem przeczytaj oficjalną dokumentację SearXNG: https://docs.searxng.org/admin/index.html
