# Bulletins de notes

Modèle à configurer avant usage.

**Briques n8n** : emailSend, googleSheets, httpRequest, scheduleTrigger

## Schéma

```mermaid
flowchart TD
  n0["Vérif hebdomadaire"]
  n1["Lire les notes (Sheets)"]
  n2["Calculer moyennes (Code)"]
  n3["Dossier complet ?"]
  n4["Générer bulletin (PDFMonkey)"]
  n5["Envoyer bulletin (Email)"]
  n6["Marquer envoyé (Sheets)"]
  n7["Dossier incomplet (ignorer)"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n3 --> n7
  n4 --> n5
  n5 --> n6
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
