# Audit SEO : un site

Sous-workflow qui note un site sur ses aspects techniques, sa performance et son SEO. Il est appelé par [Audit SEO : orchestrateur](../audit-seo-orchestrateur/) pour chaque site à auditer (le site du client et ses concurrents).

## Fonctionnement

1. Réception de l'URL depuis le workflow parent.
2. Récupération et analyse du HTML (balises, titres, structure).
3. Mesures Google PageSpeed Insights en mobile puis en desktop.
4. Calcul des scores finaux.

## Schéma

```mermaid
flowchart TD
  n0["Declencheur"]
  n1["Recuperer HTML"]
  n2["Parser HTML"]
  n3["PageSpeed Mobile"]
  n4["Extraire Scores Mobile"]
  n5["PageSpeed Desktop"]
  n6["Extraire Scores Desktop"]
  n7["Calculer Scores Finaux"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n4 --> n5
  n5 --> n6
  n6 --> n7
```

## Configuration

- Variable d'environnement : `PAGESPEED_API_KEY` (clé de l'API PageSpeed Insights).
- Importer ce workflow avant l'orchestrateur, puis reporter son identifiant dans le nœud *Auditer Chaque Site* de l'orchestrateur.

## Installation

1. Dans n8n : *Workflows* → *Import from file* → `workflow.json`.
2. Renseigner le nœud de configuration et créer les credentials indiqués ci-dessus.
3. Lancer une première exécution manuelle avec des données de test avant d'activer le workflow.
