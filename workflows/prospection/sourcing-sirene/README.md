# Sourcing Sirene

Liste des établissements par code NAF et département, sans doublons avec l’historique.

**Briques n8n** : dataTable, executeWorkflowTrigger

## Schéma

```mermaid
flowchart TD
  n0["Trigger MCP"]
  n1["Get Historique"]
  n2["Sourcing Sirene complet"]
  n0 --> n1
  n1 --> n2
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
