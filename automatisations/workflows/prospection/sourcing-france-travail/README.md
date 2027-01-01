# Sourcing France Travail

Repère les entreprises qui publient des offres en alternance et exporte un CSV.

**Briques n8n** : convertToFile, httpRequest, manualTrigger

## Schéma

```mermaid
flowchart TD
  n0["Lancer manuellement"]
  n1["Paramètres"]
  n2["Préparer les codes ROME"]
  n3["France Travail - Offres"]
  n4["Filtrer alternance + construire offres_detail"]
  n5["Export CSV"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n4 --> n5
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
