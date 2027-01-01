# Stages cliniques

Modèle à configurer avant usage.

**Briques n8n** : emailSend, googleSheets, scheduleTrigger, webhook

## Schéma

```mermaid
flowchart TD
  n0["Site déclare une place (Webhook)"]
  n1["Logger capacité (Sheets)"]
  n2["Lire étudiants en attente (Sheets)"]
  n3["Chercher un match (Code)"]
  n4["Match trouvé ?"]
  n5["Proposer au coordinateur (Email)"]
  n6["Logger proposition (Sheets)"]
  n7["Vérif quotidienne relances sites"]
  n8["Lire propositions envoyées (Sheets)"]
  n9["Filtrer sans réponse (Code)"]
  n10["Relancer le site (Email)"]
  n11["Logger relance (Sheets)"]
  n12["Rapport hebdo de capacité"]
  n13["Lire capacité (Sheets)"]
  n14["Agréger capacité (Code)"]
  n15["Envoyer rapport (Email)"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n4 --> n5
  n5 --> n6
  n7 --> n8
  n8 --> n9
  n9 --> n10
  n10 --> n11
  n12 --> n13
  n13 --> n14
  n14 --> n15
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
