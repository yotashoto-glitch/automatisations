"""Utilitaires communs aux scripts (bibliothèque standard uniquement)."""
import json
import os
import urllib.error
import urllib.request
from pathlib import Path


def _load_env():
    path = Path(__file__).resolve().parent.parent / ".env"
    if not path.exists():
        return
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        os.environ.setdefault(key.strip(), value.strip().strip('"').strip("'"))


_load_env()


def env(name, default=""):
    return os.environ.get(name, default)


def request(method, url, payload=None, headers=None, timeout=60):
    """Renvoie (code_http, corps). code_http vaut None si le serveur est injoignable."""
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    all_headers = {"Content-Type": "application/json"}
    all_headers.update({k: v for k, v in (headers or {}).items() if v})
    req = urllib.request.Request(url, data=data, headers=all_headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8")
            return resp.status, (json.loads(raw) if raw else None)
    except urllib.error.HTTPError as err:
        raw = err.read().decode("utf-8", "replace")
        try:
            return err.code, json.loads(raw)
        except ValueError:
            return err.code, raw
    except urllib.error.URLError as err:
        return None, str(err.reason)
    except TimeoutError:
        return None, "délai dépassé"
