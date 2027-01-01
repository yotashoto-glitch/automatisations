# Statistiques réglementaires

Modèle à configurer avant usage.

**Briques n8n** : emailSend, googleSheets, httpRequest, scheduleTrigger

## Schéma

```mermaid
flowchart TD
  n0["Fin de semestre"]
  n1["Lire notes (Sheets)"]
  n2["Lire présences (Sheets)"]
  n3["Lire effectifs (Sheets)"]
  n4["Calculer indicateurs (Code)"]
  n5["Générer rapport (PDFMonkey)"]
  n6["Envoyer pour validation (Email)"]
  n0 --> n1
  n0 --> n2
  n0 --> n3
  n1 --> n4
  n2 --> n4
  n3 --> n4
  n4 --> n5
  n5 --> n6
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
