# Audit SEO : comparaison avec les concurrents et rapport PDF

Lance un audit complet d'un site, le compare à ses principaux concurrents dans les résultats de recherche, puis produit un rapport PDF archivé dans Notion et journalisé dans Google Sheets.

Ce workflow appelle le sous-workflow [Audit SEO : un site](../audit-seo-site/), à importer en premier.

## Fonctionnement

1. Un formulaire demande l'URL du site, un mot-clé cible (optionnel), le nombre de concurrents (3 à 5) et si Google Search Console est connectée.
2. SerpApi récupère les concurrents positionnés sur le mot-clé.
3. Chaque site (le vôtre et les concurrents) est audité par le sous-workflow : HTML, PageSpeed mobile et desktop, scores.
4. Si Search Console est connectée, ses données de recherche sont ajoutées.
5. Un modèle Groq rédige l'analyse à partir des scores agrégés.
6. PDFMonkey génère le rapport PDF, une page est créée dans Notion et une ligne est ajoutée à Google Sheets.

## Schéma

```mermaid
flowchart TD
  n0["Declencheur Formulaire"]
  n1["Normaliser Input"]
  n2["SerpApi Recherche"]
  n3["Extraire Concurrents"]
  n4["Auditer Chaque Site"]
  n5["Agreger Audits"]
  n6["GSC Connecte ?"]
  n7["GSC Search Analytics"]
  n8["Formater GSC"]
  n9["Pas de GSC"]
  n10["Preparer Prompt IA"]
  n11["Groq Analyse"]
  n12["Parser Reponse Groq"]
  n13["PDFMonkey Generer PDF"]
  n14["Notion Creer Page"]
  n15["Google Sheets Logger"]
  n0 --> n1
  n1 --> n2
  n1 --> n6
  n2 --> n3
  n3 --> n4
  n4 --> n5
  n5 --> n10
  n6 --> n7
  n6 --> n9
  n7 --> n8
  n10 --> n11
  n11 --> n12
  n12 --> n13
  n13 --> n14
  n14 --> n15
```

## Configuration

- **Ordre d'import** : d'abord `audit-seo-site`, puis ce workflow. Dans le nœud *Auditer Chaque Site*, remplacer `REMPLACER_PAR_ID_SOUS_WORKFLOW` par le sous-workflow importé.
- **Variables d'environnement** : `SERPAPI_KEY`, `GROQ_API_KEY`, `PDFMONKEY_API_KEY`. Selon la version de n8n, l'accès aux variables d'environnement dans les expressions doit être autorisé (`N8N_BLOCK_ENV_ACCESS_IN_NODE=false`).
- **Credentials** : Notion, Google Sheets et, pour l'option Search Console, un accès OAuth Google.
- **Modèle PDFMonkey** : un template de document est nécessaire.

## Points de vigilance

- Les scores PageSpeed et les résultats de recherche varient d'une exécution à l'autre : comparer les sites dans la même exécution.
- L'analyse rédigée par le modèle est une aide, à relire avant de l'envoyer à un client.

## Installation

1. Dans n8n : *Workflows* → *Import from file* → `workflow.json`.
2. Renseigner le nœud de configuration et créer les credentials indiqués ci-dessus.
3. Lancer une première exécution manuelle avec des données de test avant d'activer le workflow.
