# Conformité des dossiers

Modèle à configurer avant usage.

**Briques n8n** : emailSend, googleSheets, httpRequest, scheduleTrigger

## Schéma

```mermaid
flowchart TD
  n0["Vérif quotidienne"]
  n1["Lire dossiers conformité (Sheets)"]
  n2["Détecter expirations (Code)"]
  n3["Déjà expiré ?"]
  n4["Alerter chef (document expiré)"]
  n5["Relancer étudiant (WhatsApp)"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n2 --> n5
  n3 --> n4
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
