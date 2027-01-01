# Présences et absences

Modèle à configurer avant usage.

**Briques n8n** : emailSend, googleSheets, httpRequest, scheduleTrigger, webhook

## Schéma

```mermaid
flowchart TD
  n0["Scan QR code (Webhook)"]
  n1["Enregistrer présence (Sheets)"]
  n2["Vérif hebdo des absences"]
  n3["Lire liste attendue (Sheets)"]
  n4["Lire présences réelles (Sheets)"]
  n5["Calculer absences (Code)"]
  n6["Alerter étudiant (WhatsApp)"]
  n7["Copie chef de département (Email)"]
  n0 --> n1
  n2 --> n3
  n3 --> n4
  n4 --> n5
  n5 --> n6
  n5 --> n7
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
