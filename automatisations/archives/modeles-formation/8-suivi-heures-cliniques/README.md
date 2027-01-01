# Heures cliniques

Modèle à configurer avant usage.

**Briques n8n** : emailSend, googleSheets, scheduleTrigger

## Schéma

```mermaid
flowchart TD
  n0["Vérif hebdomadaire"]
  n1["Lire log des heures (Sheets)"]
  n2["Lire exigences par cohorte (Sheets)"]
  n3["Calculer déficit d'heures (Code)"]
  n4["Alerter étudiant (Email)"]
  n5["Logger alerte (Sheets)"]
  n0 --> n1
  n0 --> n2
  n1 --> n3
  n2 --> n3
  n3 --> n4
  n3 --> n5
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
