#!/usr/bin/env python3
"""Vérifie que toute la stack locale répond, avant une démo."""
import sys

from common import env, request

LAYA_URL = env("LAYA_URL", "http://localhost:8888/v1/systemone")
LAYA_KEY = env("LAYA_KEY")
LAYA_MODEL = env("LAYA_MODEL", "laya-multilingual")
LLM_URL = env("LLM_URL", "http://localhost:11434/v1/chat/completions")
LLM_MODEL = env("LLM_MODEL", "qwen2.5:14b")
EMBED_URL = env("EMBED_URL", "http://localhost:11434/v1/embeddings")
EMBED_MODEL = env("EMBED_MODEL", "nomic-embed-text")
QDRANT_URL = env("QDRANT_URL", "http://localhost:6333")
QDRANT_KEY = env("QDRANT_KEY")
COLLECTION = env("QDRANT_COLLECTION", "assurance_kb_demo")
N8N_BASE_URL = env("N8N_BASE_URL", "http://localhost:5678")


def check_laya():
    headers = {"Authorization": "Bearer " + LAYA_KEY} if LAYA_KEY else {}
    payload = {
        "model": LAYA_MODEL,
        "state": "Bonjour, je voudrais un devis pour assurer ma voiture.",
        "questions": {"route": {
            "type": "choice",
            "instructions": "Quel est le motif de cet email ?",
            "criteria": {"devis": "demande de devis", "sinistre": "déclaration de sinistre"},
        }},
    }
    code, body = request("POST", LAYA_URL, payload, headers, timeout=120)
    if code == 200 and isinstance(body, dict) and "answers" in body:
        answer = body["answers"]["route"]
        return True, "route=%s (p=%.2f)" % (answer["choice"], answer["probabilities"][answer["choice"]])
    return False, "HTTP %s %s" % (code, str(body)[:150])


def check_llm():
    payload = {"model": LLM_MODEL, "max_tokens": 8, "stream": False,
               "messages": [{"role": "user", "content": "Réponds par OK."}]}
    code, body = request("POST", LLM_URL, payload, timeout=180)
    if code == 200 and isinstance(body, dict) and body.get("choices"):
        return True, "modèle %s répond" % LLM_MODEL
    return False, "HTTP %s %s" % (code, str(body)[:150])


def check_embed():
    code, body = request("POST", EMBED_URL, {"model": EMBED_MODEL, "input": "test"}, timeout=120)
    if code == 200 and isinstance(body, dict) and body.get("data"):
        return True, "dimension %d" % len(body["data"][0]["embedding"])
    return False, "HTTP %s %s" % (code, str(body)[:150])


def check_qdrant():
    code, body = request("GET", QDRANT_URL + "/collections", headers={"api-key": QDRANT_KEY})
    if code != 200:
        return False, "HTTP %s %s" % (code, str(body)[:150])
    names = [c["name"] for c in body.get("result", {}).get("collections", [])]
    if COLLECTION in names:
        return True, "collection '%s' présente" % COLLECTION
    return True, "joignable, mais collection '%s' absente (lance seed_qdrant.py)" % COLLECTION


def check_n8n():
    code, body = request("GET", N8N_BASE_URL + "/healthz")
    if code == 200:
        return True, "n8n répond"
    return False, "HTTP %s %s" % (code, str(body)[:150])


CHECKS = [
    ("Laya (décision)", check_laya),
    ("Qwen (rédaction)", check_llm),
    ("Embedding", check_embed),
    ("Qdrant", check_qdrant),
    ("n8n", check_n8n),
]

if __name__ == "__main__":
    failures = 0
    for name, fn in CHECKS:
        ok, detail = fn()
        failures += 0 if ok else 1
        print("%s  %-18s %s" % ("OK " if ok else "KO ", name, detail))
    sys.exit(1 if failures else 0)
