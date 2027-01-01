# Tri intelligent des emails d'un courtier en assurance (démo locale)

Démonstration de bout en bout qui fait travailler une pile entièrement locale : **Laya** classe l'email, **Qdrant** retrouve les fiches utiles, **Qwen** rédige un brouillon et **n8n** orchestre. Aucune donnée ne quitte la machine.

> **Statut des tests.** La logique des nœuds de code et les scripts Python ont été testés sur des serveurs simulés. Le workflow n8n n'a pas encore été exécuté de bout en bout avec de vrais modèles. Faire un premier passage complet avant toute démonstration à un client (voir « Dépannage »).

## 1. Ce que fait la démo

Un email arrive par webhook. Le workflow :

1. pose 4 questions à **Laya** en un seul appel : motif (6 choix), urgence (score de 0 à 2), risque de départ (oui/non), demande de rendez-vous (oui/non) ;
2. applique des **règles métier** sur les probabilités : ce sont les règles qui décident, pas le modèle ;
3. si un brouillon est utile : calcule l'**embedding** de l'email, cherche les 3 fiches les plus proches dans **Qdrant**, puis **Qwen** rédige un brouillon à partir de ces fiches uniquement ;
4. renvoie un JSON : décision, signaux, brouillon, sources.

```mermaid
flowchart LR
  A[Email reçu<br/>webhook] --> B[Laya<br/>motif, urgence,<br/>départ, rdv]
  B --> C{Règles métier}
  C -->|confiance faible| H[Revue humaine]
  C -->|hors sujet| X[Classé sans suite]
  C -->|cas traitable| D[Embedding]
  D --> E[Qdrant<br/>3 fiches proches]
  E --> F[Qwen<br/>brouillon]
  F --> R[Réponse JSON]
  H --> R
  X --> R
```

### Les actions possibles

| Action | Déclencheur (réglable) |
|---|---|
| `revue_humaine` | probabilité du motif < `seuil_route` (0,7) |
| `classer_sans_suite` | motif « autre » (spam, hors sujet) |
| `alerte_immediate` | motif sinistre et urgence ≥ `seuil_urgence` (1,5) |
| `alerte_retention` | probabilité de départ ≥ `seuil_depart` (0,7) |
| `lead_chaud` | motif devis et demande de rendez-vous ≥ 0,5 |
| `reponse_standard` | tout le reste |

Les règles sont testées dans cet ordre. Laya ne fait que **prédire** ; l'action vient des règles. Un sinistre urgent déclenche une alerte et un brouillon, jamais une décision d'indemnisation.

## 2. Contenu du dossier

```
tri-emails-assurance/
├── README.md
├── .env.example                   configuration des scripts Python
├── n8n/workflow_demo_laya.json    workflow à importer dans n8n
├── kb/assurance_kb.json           11 fiches FICTIVES à remplacer chez un vrai client
├── samples/emails.json            9 emails d'exemple avec résultat attendu
└── scripts/
    ├── check_stack.py             vérifie que tous les services répondent
    ├── seed_qdrant.py             indexe la base de connaissances
    └── send_samples.py            envoie les emails et calcule la précision
```

Les scripts n'utilisent que la bibliothèque standard de Python 3 : rien à installer.

## 3. Installation pas à pas

### Prérequis

- **Laya** servi par l'application Unsloth : *Settings → API → Decision API → Serve requests*. Le modèle par défaut (multilingue, 678 Mo) se télécharge à la première activation. Noter l'URL (`http://localhost:8888`) et, si besoin, la clé.
- **Qwen** derrière une API compatible OpenAI (`/v1/chat/completions`) : Ollama, llama-server ou LM Studio.
- Un **modèle d'embedding** derrière `/v1/embeddings` (avec Ollama, `nomic-embed-text` convient).
- **Qdrant**, dans une version récente : l'API `/points/query` est utilisée.
- **n8n**.

### Étape 1 : configurer les scripts

```bash
cp .env.example .env
# éditer .env : URLs, noms de modèles, clés éventuelles
```

### Étape 2 : vérifier la pile

```bash
python scripts/check_stack.py
```

Les 5 lignes doivent afficher `OK`. Au premier appel, Laya met 10 à 20 secondes à charger son modèle.

### Étape 3 : indexer la base de connaissances

```bash
python scripts/seed_qdrant.py
```

Cela crée la collection `assurance_kb_demo` (nom volontairement distinct pour ne rien écraser) et lance une recherche de test. Après un changement de modèle d'embedding (la dimension change), relancer avec `--recreate`.

### Étape 4 : importer le workflow dans n8n

1. n8n → *Workflows* → *Import from file* → `n8n/workflow_demo_laya.json`.
2. Ouvrir le nœud **Config** et régler les URLs. **Si n8n tourne dans Docker**, remplacer `localhost` par `host.docker.internal` (valeur par défaut du workflow). Si n8n tourne directement sur la machine, utiliser `localhost`.
3. Ajuster `laya_model`, `llm_model`, `embed_model` et `collection` comme dans `.env`.
4. **Activer** le workflow (interrupteur en haut à droite).

Pour tester sans activer : cliquer sur *Execute workflow* dans n8n et envoyer les emails vers `/webhook-test/laya-demo` (`python scripts/send_samples.py --url http://localhost:5678/webhook-test/laya-demo`). Le mode test n'accepte qu'un email par clic sur *Execute workflow*.

### Étape 5 : lancer la démo

```bash
python scripts/send_samples.py            # les 9 emails + précision
python scripts/send_samples.py --only 2   # le sinistre urgent seul
python scripts/send_samples.py --verbose  # avec les brouillons de Qwen
```

## 4. Lire un résultat

```json
{
  "email": { "from": "...", "subject": "URGENT dégât des eaux cette nuit" },
  "laya": { "route": "sinistre", "p_route": 0.97, "urgence": 1.9, "depart": 0.04, "rdv": 0.31 },
  "decision": { "action": "alerte_immediate", "priorite": 1, "raison": "Sinistre jugé urgent (urgence 1.90)" },
  "brouillon": "Bonjour, ...",
  "sources": ["Dégât des eaux : premiers réflexes", "..."]
}
```

- `urgence` : note entre 0 et 2 (0 = pas urgent, 1 = sous 48 h, 2 = aujourd'hui).
- `depart` et `rdv` : probabilité que la réponse soit « oui ».
- `sources` : fiches Qdrant sur lesquelles Qwen s'est appuyé (traçabilité).

## 5. Pourquoi ces choix techniques

- **Décision sur `probabilities`, pas sur `confidence`.** La documentation d'Unsloth recommande de seuiller les probabilités et précise que la formule de `confidence` diffère de celle de Jev.
- **Les 4 questions partent dans un seul appel**, ce que la documentation de l'API recommande pour mutualiser l'entrée.
- **Modèle multilingue** (`laya-multilingual`) : les emails sont en français et ce checkpoint couvre plus de 100 langues. Le checkpoint « typed decisions » est limité à l'anglais.
- **Emails tronqués à 2000 caractères** : le checkpoint multilingue a un contexte de 1024 tokens.
- **Qwen ne reçoit que les fiches retrouvées**, avec la consigne de ne rien inventer (délais, montants, garanties).

## 6. Adapter la démo à un vrai client

| Pour changer… | Où |
|---|---|
| les motifs possibles ou leurs descriptions | nœud *Préparer requête Laya*, objet `criteria` de `route` |
| les signaux (ajouter « réclamation », « sinistre corporel »…) | même nœud : ajouter une question `noul` ou `score` |
| les seuils | nœud *Config* |
| les règles de décision | nœud *Règles métier* |
| les connaissances du cabinet | `kb/assurance_kb.json`, puis `seed_qdrant.py` |
| le ton et la consigne des brouillons | nœud *Préparer prompt* |
| un autre secteur (immobilier…) | motifs (vente, location, estimation, visite…), fiches, consignes |

Limites de l'API Unsloth : 64 questions par requête, 255 options par choix, 10 niveaux par score ; au-delà d'environ 20 options décrites, les libellés sont tronqués.

## 7. Limites à connaître

- **Le modèle de base n'est pas adapté à un domaine précis.** Sans fine-tuning sur des données du domaine et sans évaluation sur les emails réels d'un cabinet, les résultats peuvent être moyens.
- Les colonnes « attendu » de `emails.json` sont des hypothèses de démonstration, pas une mesure.
- Le workflow n'envoie rien : le brouillon est renvoyé en JSON. Brancher Gmail, Outlook, WhatsApp ou un CRM est la suite naturelle (nœuds n8n standards).
- Le contenu de `kb/` est fictif et ne doit pas être présenté comme la documentation réelle d'un cabinet.
- Les emails contiennent des données personnelles : en situation réelle, prévoir un cadre RGPD (information, durée de conservation, revue humaine).

## 8. Dépannage

| Symptôme | Cause probable et correction |
|---|---|
| `check_stack` : Laya KO, connexion refusée | « Serve requests » non activé dans Unsloth, ou mauvais port |
| Premier appel très lent | Chargement du modèle (10 à 20 s) : relancer |
| n8n : « ECONNREFUSED » sur un service local | n8n est dans Docker : utiliser `host.docker.internal`. Sous Linux, ajouter `--add-host=host.docker.internal:host-gateway` au conteneur n8n |
| Webhook : 404 | Workflow non activé, ou URL `/webhook-test/` utilisée sans avoir cliqué sur *Execute workflow* |
| Qdrant : 404 sur `/points/query` | Qdrant trop ancien : remplacer l'URL du nœud *Qdrant recherche* par `.../points/search` et le corps par `{ vector: ..., limit: 3, with_payload: true }` ; la réponse sera dans `result` (liste) au lieu de `result.points` |
| Qdrant : erreur de dimension | Le modèle d'embedding a changé : `seed_qdrant.py --recreate` |
| Brouillon qui commence par du texte de réflexion | Qwen3 : le nœud retire déjà les balises `<think>` ; sinon ajouter `/no_think` dans la consigne utilisateur |
| Erreur « Réponse Laya inattendue » | Le serveur a renvoyé une erreur : ouvrir le nœud *Laya décision* pour lire le message, vérifier la clé et `laya_model` |
| Le nœud *Config* écrase les réglages à l'import | Normal : le workflow importé contient les valeurs par défaut, à régler après chaque import |

## 9. Sources

- Documentation Unsloth, « Run and Serve Decision Models Locally » (API `POST /v1/systemone`, types `choice` / `noul` / `score`, tailles des checkpoints, limites).
- Documentation Baseten, « Decision models » (format de requête et de réponse System One, seuil sur `probabilities`).
- Modèle : Laya, par Convai Innovations (poids ouverts, Apache-2.0 d'après les fiches Hugging Face consultées).
