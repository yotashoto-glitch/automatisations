#!/usr/bin/env python3
"""Envoie les emails d'exemple au webhook n8n et affiche un tableau + la précision.

Usage :
  python scripts/send_samples.py              # tous les emails
  python scripts/send_samples.py --only 2     # un seul email (numéro dans le tableau)
  python scripts/send_samples.py --verbose    # affiche aussi le brouillon de Qwen
  python scripts/send_samples.py --url http://localhost:5678/webhook-test/laya-demo
"""
import argparse
import json
import time
from pathlib import Path

from common import env, request

SAMPLES = Path(__file__).resolve().parent.parent / "samples" / "emails.json"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--url", default=env("N8N_WEBHOOK_URL", "http://localhost:5678/webhook/laya-demo"))
    parser.add_argument("--only", type=int)
    parser.add_argument("--verbose", action="store_true")
    args = parser.parse_args()

    emails = json.loads(SAMPLES.read_text(encoding="utf-8"))
    route_total = route_ok = action_ok = 0
    for number, item in enumerate(emails, start=1):
        if args.only and args.only != number:
            continue
        started = time.time()
        code, body = request("POST", args.url, item["email"], timeout=300)
        elapsed = time.time() - started
        if code != 200 or not isinstance(body, dict) or "laya" not in body:
            print("#%d  ERREUR HTTP %s : %s" % (number, code, str(body)[:200]))
            continue
        laya, decision = body["laya"], body["decision"]
        expected_route, expected_action = item.get("route_attendu"), item.get("action_attendue")
        if expected_route:
            route_total += 1
            route_ok += laya["route"] == expected_route
        action_ok += decision["action"] == expected_action
        print("#%d  %-45s" % (number, item["email"]["subject"][:45]))
        print("    motif   : %-14s p=%.2f   attendu: %-14s %s" % (
            laya["route"], laya["p_route"], expected_route or "-",
            "OK" if laya["route"] == expected_route else ("--" if not expected_route else "KO")))
        print("    signaux : urgence=%.2f  départ=%.2f  rdv=%.2f" % (
            laya["urgence"], laya["depart"], laya["rdv"]))
        print("    action  : %-18s attendu: %-18s %s   (%.1fs)" % (
            decision["action"], expected_action,
            "OK" if decision["action"] == expected_action else "KO", elapsed))
        if args.verbose and body.get("brouillon"):
            print("    brouillon :\n      " + body["brouillon"].replace("\n", "\n      "))
        print()

    if not args.only:
        print("Précision du motif : %d/%d" % (route_ok, route_total))
        print("Action correcte    : %d/%d" % (action_ok, len(emails)))
        print("(Les valeurs 'attendu' sont des hypothèses de démo : la vraie mesure se fait "
              "sur les emails étiquetés du client.)")


if __name__ == "__main__":
    main()
