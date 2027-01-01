# Réservation restaurant sur WhatsApp

Confirme une réservation et relance après 2 h.

**Briques n8n** : googleSheets, httpRequest, webhook

## Schéma

```mermaid
flowchart TD
  n0["Webhook - Nouvelle réservation"]
  n1["Formater les données"]
  n2["Enregistrer dans Google Sheets"]
  n3["Envoyer confirmation WhatsApp"]
  n4["Attendre 2h"]
  n5["Relire le statut"]
  n6["Toujours en attente ?"]
  n7["Envoyer relance WhatsApp"]
  n8["Marquer relance envoyée"]
  n9["Déjà confirmée - Fin"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n4 --> n5
  n5 --> n6
  n6 --> n7
  n6 --> n9
  n7 --> n8
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
