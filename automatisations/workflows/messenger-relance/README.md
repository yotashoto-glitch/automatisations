# Réponse automatique sur Messenger et relance à 48 h

Répond aux messages reçus sur une Page Facebook avec une réponse courte générée par un modèle Claude, puis relance le prospect s'il n'a pas réécrit au bout de 48 h.

## Fonctionnement

1. Meta appelle le webhook à chaque message reçu sur la Page (y compris la vérification initiale du webhook, avec contrôle du `verify_token`).
2. Le workflow répond `200 OK` immédiatement, sinon Meta renvoie l'événement.
3. Les échos (ses propres messages renvoyés en événement) sont ignorés.
4. Claude (`claude-sonnet-4-6`, 300 tokens maximum) génère une réponse courte orientée prise de rendez-vous, selon le `system_prompt` du nœud de configuration.
5. La réponse part via l'API Send de Messenger.
6. Après 48 h, le workflow vérifie si le prospect a réécrit. Sinon, il envoie une relance.

## Schéma

```mermaid
flowchart TD
  n0["Config Messenger"]
  n1["Webhook Messenger"]
  n2["Est verification Meta ?"]
  n3["Token valide ?"]
  n4["Repondre challenge"]
  n5["Repondre 403"]
  n6["Repondre 200 OK"]
  n7["Extraire message"]
  n8["Ignorer echo ?"]
  n9["Ignore - echo"]
  n10["Generer reponse IA"]
  n11["Extraire texte IA"]
  n12["Envoyer message Messenger"]
  n13["Attendre 48h"]
  n14["Verifier reponse recue"]
  n15["Le prospect a-t-il repondu ?"]
  n16["A repondu ?"]
  n17["Deja repondu - rien a faire"]
  n18["Envoyer relance 48h"]
  n1 --> n2
  n2 --> n3
  n2 --> n6
  n3 --> n4
  n3 --> n5
  n6 --> n7
  n7 --> n8
  n8 --> n10
  n8 --> n9
  n10 --> n11
  n11 --> n12
  n12 --> n13
  n13 --> n14
  n14 --> n15
  n15 --> n16
  n16 --> n17
  n16 --> n18
```

## Configuration

**Côté Meta** : créer une application sur developers.facebook.com avec le produit Messenger, générer un jeton d'accès de Page permanent (pas le jeton de 24 h), abonner le webhook au champ `messages` avec l'URL du nœud Webhook, et choisir un `verify_token`.

**Nœud Config Messenger** :

| Champ | Rôle |
|---|---|
| `page_id` | Identifiant de la Page |
| `page_access_token` | Jeton d'accès de la Page |
| `verify_token` | Chaîne choisie, à reporter dans la configuration du webhook Meta |
| `anthropic_api_key` | Clé de l'API Claude |
| `system_prompt` | Consigne donnée au modèle (ton, objectif, limites) |

## Points de vigilance

- **Fenêtre de messagerie.** Meta limite les messages envoyés plus de 24 h après le dernier message de l'utilisateur. La relance à 48 h peut donc être refusée selon la configuration de la Page : à tester et, si besoin, à adapter.
- **Versions figées** : Graph API `v19.0` et identifiant de modèle Claude écrits dans les nœuds HTTP. À vérifier et mettre à jour.
- **Secrets.** Les clés saisies dans le nœud de configuration sont enregistrées dans le workflow : ne jamais publier une version contenant de vraies valeurs.
- **Réponses automatiques.** Relire régulièrement les conversations réelles et prévoir un passage à un humain pour les demandes sensibles.

## Installation

1. Dans n8n : *Workflows* → *Import from file* → `workflow.json`.
2. Renseigner le nœud de configuration et créer les credentials indiqués ci-dessus.
3. Lancer une première exécution manuelle avec des données de test avant d'activer le workflow.
