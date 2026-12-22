#!/usr/bin/env python3
"""Sprawdza działanie włączonych silników SearXNG (lokalna instancja).

Użycie:
  ./check_engines.py [--url http://127.0.0.1:8888] [--query test] [--timeout 10] [--delay 0.5]
"""

from __future__ import annotations

import argparse
import json
import sys
import time
import urllib.parse
import urllib.request
from urllib.error import HTTPError, URLError


def fetch_json(url: str, timeout: int) -> dict:
    req = urllib.request.Request(url, headers={"User-Agent": "searxng-local-check/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8", errors="replace"))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", default="http://127.0.0.1:8888", help="Base URL SearXNG")
    ap.add_argument("--query", default="test", help="Zapytanie testowe")
    ap.add_argument("--timeout", type=int, default=10, help="Timeout na silnik (sekundy)")
    ap.add_argument("--delay", type=float, default=0.4, help="Przerwa między testami (sekundy)")
    ap.add_argument("--only", default="", help="Testuj tylko te silniki (csv nazw)")
    args = ap.parse_args()

    base = args.url.rstrip("/")
    try:
        config = fetch_json(f"{base}/config", timeout=args.timeout)
    except Exception as e:
        print(f"ERROR: nie mogę pobrać /config z {base}: {e}", file=sys.stderr)
        print("Czy SearXNG działa? (sx / ./start.sh)", file=sys.stderr)
        return 2

    engines = [e for e in config.get("engines", []) if isinstance(e, dict) and e.get("enabled")]
    if args.only:
        wanted = {x.strip().lower() for x in args.only.split(",") if x.strip()}
        engines = [e for e in engines if e.get("name", "").lower() in wanted]

    if not engines:
        print("Brak silników do sprawdzenia.")
        return 1

    print(f"Sprawdzam {len(engines)} silników na {base} (query={args.query!r}, timeout={args.timeout}s)\n")

    ok = empty = errors = timeouts = 0
    results = []

    for i, eng in enumerate(engines, 1):
        name = eng.get("name", "?")
        cats = ",".join(eng.get("categories", []))
        params = urllib.parse.urlencode({"q": args.query, "format": "json", "engines": name})
        url = f"{base}/search?{params}"
        status = "OK"
        detail = ""
        t0 = time.time()
        try:
            data = fetch_json(url, timeout=args.timeout)
            dt = time.time() - t0
            n = len(data.get("results", []) or [])
            errs = data.get("unresponsive_engines", []) or []
            if any(name.lower() == str(x[0]).lower() for x in errs if isinstance(x, (list, tuple)) and x):
                status = "ERROR"
                # unresponsive_engines entries can be [name, reason]
                reason = next((x[1] for x in errs if isinstance(x, (list, tuple)) and str(x[0]).lower() == name.lower()), "")
                detail = str(reason)[:120]
                errors += 1
            elif n == 0:
                status = "EMPTY"
                detail = f"{dt:.1f}s"
                empty += 1
            else:
                status = "OK"
                detail = f"{n} wyników, {dt:.1f}s"
                ok += 1
        except HTTPError as e:
            dt = time.time() - t0
            status = "HTTP"
            detail = f"{e.code}, {dt:.1f}s"
            errors += 1
        except (URLError, TimeoutError) as e:
            dt = time.time() - t0
            status = "TIMEOUT"
            detail = f"{dt:.1f}s"
            timeouts += 1
        except Exception as e:
            dt = time.time() - t0
            status = "ERROR"
            detail = f"{type(e).__name__}: {e}"[:120]
            errors += 1

        results.append((status, name, cats, detail))
        print(f"[{i:>2}/{len(engines)}] {status:<7} {name:<30} {detail}")
        if args.delay > 0:
            time.sleep(args.delay)

    print("\nPodsumowanie:")
    print(f"  OK:      {ok}")
    print(f"  EMPTY:   {empty}")
    print(f"  ERROR:   {errors}")
    print(f"  TIMEOUT: {timeouts}")

    bad = [(s, n, c, d) for s, n, c, d in results if s in {"ERROR", "TIMEOUT", "HTTP"}]
    if bad:
        print("\nDo sprawdzenia/ew. wyłączenia:")
        for s, n, c, d in bad:
            print(f"  - name: {n!s}  # {s}: {d}")
    else:
        print("\nBrak oczywistych timeoutów/błędów.")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
