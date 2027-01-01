# Emploi du temps

Modèle à configurer avant usage.

**Briques n8n** : emailSend, googleSheets, scheduleTrigger, webhook

## Schéma

```mermaid
flowchart TD
  n0["Enseignant déclare indisponibilité (Webhook)"]
  n1["Trouver le cours concerné (Sheets)"]
  n2["Lire vacataires disponibles (Sheets)"]
  n3["Chercher un remplaçant (Code)"]
  n4["Remplaçant trouvé ?"]
  n5["Solliciter le remplaçant (Email)"]
  n6["Alerter chef (aucun remplaçant)"]
  n7["Vérif quotidienne des conflits"]
  n8["Lire planning complet (Sheets)"]
  n9["Détecter conflits (Code)"]
  n10["Alerter conflits (Email)"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n4 --> n5
  n4 --> n6
  n7 --> n8
  n8 --> n9
  n9 --> n10
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
