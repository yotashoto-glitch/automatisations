#!/usr/bin/env python3
"""Indexe la base de connaissances fictive dans Qdrant.

Usage :
  python scripts/seed_qdrant.py            # ajoute / met à jour les documents
  python scripts/seed_qdrant.py --recreate # supprime puis recrée la collection
"""
import json
import sys
from pathlib import Path

from common import env, request

EMBED_URL = env("EMBED_URL", "http://localhost:11434/v1/embeddings")
EMBED_MODEL = env("EMBED_MODEL", "nomic-embed-text")
QDRANT_URL = env("QDRANT_URL", "http://localhost:6333")
QDRANT_HEADERS = {"api-key": env("QDRANT_KEY")}
COLLECTION = env("QDRANT_COLLECTION", "assurance_kb_demo")
KB_PATH = Path(__file__).resolve().parent.parent / "kb" / "assurance_kb.json"


def fail(message):
    sys.exit("ERREUR : " + message)


def embed(text):
    code, body = request("POST", EMBED_URL, {"model": EMBED_MODEL, "input": text}, timeout=120)
    if code != 200 or not isinstance(body, dict) or not body.get("data"):
        fail("embedding impossible (HTTP %s) %s" % (code, str(body)[:200]))
    return body["data"][0]["embedding"]


def main():
    documents = json.loads(KB_PATH.read_text(encoding="utf-8"))["documents"]
    print("Calcul des embeddings pour %d documents..." % len(documents))
    vectors = [embed(d["titre"] + "\n" + d["texte"]) for d in documents]
    dimension = len(vectors[0])

    base = "%s/collections/%s" % (QDRANT_URL, COLLECTION)
    code, _ = request("GET", base, headers=QDRANT_HEADERS)
    exists = code == 200
    if exists and "--recreate" in sys.argv:
        request("DELETE", base, headers=QDRANT_HEADERS)
        exists = False
    if not exists:
        code, body = request("PUT", base, {"vectors": {"size": dimension, "distance": "Cosine"}},
                             QDRANT_HEADERS)
        if code != 200:
            fail("création de la collection (HTTP %s) %s" % (code, str(body)[:200]))
        print("Collection '%s' créée (dimension %d)." % (COLLECTION, dimension))
    else:
        print("Collection '%s' existante : mise à jour des documents." % COLLECTION)

    points = [{"id": d["id"], "vector": v, "payload": {"titre": d["titre"], "texte": d["texte"]}}
              for d, v in zip(documents, vectors)]
    code, body = request("PUT", base + "/points?wait=true", {"points": points}, QDRANT_HEADERS)
    if code != 200:
        fail("insertion (HTTP %s) %s — si le message parle de dimension, relance avec --recreate"
             % (code, str(body)[:200]))
    print("%d documents indexés." % len(points))

    question = "J'ai un dégât des eaux chez moi, que faire ?"
    code, body = request("POST", base + "/points/query",
                         {"query": embed(question), "limit": 2, "with_payload": True},
                         QDRANT_HEADERS)
    if code == 200:
        print("Test de recherche : « %s »" % question)
        for point in body["result"]["points"]:
            print("  - %.3f  %s" % (point["score"], point["payload"]["titre"]))
    else:
        print("Recherche de test KO (HTTP %s) : voir README, section Dépannage." % code)


if __name__ == "__main__":
    main()
