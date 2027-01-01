# Automatisations n8n et IA

Workflows et projets de démonstration de Fred Automatise. Chaque dossier contient un README, un schéma et le JSON importable dans n8n.

## Projets complets (exécutables en local)

| Projet | Ce que ça fait | Stack |
|---|---|---|
| [Marchés publics](projets/marches-publics/) | Analyse un appel d'offres (PDF ou texte), extrait les critères et propose GO / A_VOIR / NO_GO | n8n, Postgres + pgvector, Ollama, Docker |
| [Tri d'emails d'assurance](projets/tri-emails-assurance/) | Classe les emails d'un courtier, applique des règles métier et prépare un brouillon à partir d'une base de connaissances | n8n, Qdrant, Laya, Qwen |

## Workflows n8n

| Workflow | Ce que ça fait | Services |
|---|---|---|
| [Paniers abandonnés et winback](workflows/panier-abandonne/) | Relance les paniers abandonnés (email, WhatsApp, email) et réactive les clients inactifs depuis 60 jours | Shopify, WhatsApp Cloud API, SMTP |
| [Messenger : réponse et relance à 48 h](workflows/messenger-relance/) | Répond aux messages d'une Page avec un modèle Claude et relance les prospects silencieux | Meta Messenger, Claude |
| [Tri de candidatures](workflows/tri-candidatures/) | Deux analyses IA indépendantes, puis arbitrage en cas d'écart, avec revue humaine obligatoire | Claude, SerpAPI, Apify, Google Sheets |
| [Audit SEO : orchestrateur](workflows/audit-seo-orchestrateur/) | Compare un site à ses concurrents et produit un rapport PDF | SerpApi, PageSpeed, Groq, PDFMonkey, Notion |
| [Audit SEO : un site](workflows/audit-seo-site/) | Note un site sur le technique, la performance et le SEO (sous-workflow de l'orchestrateur) | PageSpeed Insights |

<!-- PROSPECTION:DEBUT -->
## Prospection

| Workflow | Ce que ça fait |
|---|---|
| [Enrichissement de leads](workflows/prospection/enrichissement-leads/) | Trouve le site, un contact RH, l'email et le téléphone de chaque entreprise, en respectant un quota d'API |
| [Sourcing France Travail](workflows/prospection/sourcing-france-travail/) | Repère les entreprises qui publient des offres en alternance et exporte un CSV |
| [Sourcing Sirene](workflows/prospection/sourcing-sirene/) | Liste les établissements par code NAF et département, sans doublons avec l'historique |
<!-- PROSPECTION:FIN -->

## Conventions du dépôt

- **Aucun secret.** Les valeurs à renseigner sont marquées `REMPLACER_…` ou lues dans des variables d'environnement. Ne jamais exporter un workflow contenant de vraies clés.
- **Données fictives.** Les emails, documents et fiches d'exemple sont inventés.
- **Données personnelles.** Les workflows qui en traitent (candidatures, contacts, messages clients) signalent leurs points de vigilance RGPD dans leur README.
- **Versions.** Les API évoluent : vérifier les versions et les identifiants de modèles indiqués dans chaque README avant de déployer.
