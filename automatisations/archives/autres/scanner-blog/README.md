# Index d’un blog Markdown

Lit les articles et génère un index JSON.

**Briques n8n** : aggregate, convertToFile, manualTrigger, readWriteFile

## Schéma

```mermaid
flowchart TD
  n0["Manual Trigger"]
  n1["Lire Fichiers Markdown"]
  n2["Extraire Frontmatter"]
  n3["Regrouper Articles"]
  n4["Convertir en Fichier JSON"]
  n5["Écrire blog-index.json"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n4 --> n5
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
