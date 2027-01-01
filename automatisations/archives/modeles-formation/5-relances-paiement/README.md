# Relances de paiement

Modèle à configurer avant usage.

**Briques n8n** : googleSheets, httpRequest, scheduleTrigger

## Schéma

```mermaid
flowchart TD
  n0["Vérif hebdomadaire"]
  n1["Lire inscrits (Sheets)"]
  n2["Lire paiements reçus (Sheets)"]
  n3["Fusionner (Merge)"]
  n4["Identifier retardataires (Code)"]
  n5["Déjà relancé cette semaine ? (Sheets)"]
  n6["Relance autorisée ?"]
  n7["Relancer (WhatsApp)"]
  n8["Logger la relance (Sheets)"]
  n0 --> n1
  n0 --> n2
  n1 --> n3
  n2 --> n3
  n3 --> n4
  n4 --> n5
  n5 --> n6
  n6 --> n7
  n7 --> n8
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
