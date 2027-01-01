# FAQ automatique

Modèle à configurer avant usage.

**Briques n8n** : emailSend, googleSheets, httpRequest, webhook

## Schéma

```mermaid
flowchart TD
  n0["Message entrant (Email/WhatsApp)"]
  n1["Lire base FAQ (Sheets)"]
  n2["Classifier et matcher FAQ (Code)"]
  n3["Réponse auto possible ?"]
  n4["Canal WhatsApp ?"]
  n5["Répondre (WhatsApp)"]
  n6["Répondre (Email)"]
  n7["Transférer au chef de département"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n3 --> n7
  n4 --> n5
  n4 --> n6
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
