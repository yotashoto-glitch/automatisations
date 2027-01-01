# Reporting d’accréditation

Modèle à configurer avant usage.

**Briques n8n** : emailSend, extractFromFile, googleDrive, googleSheets, httpRequest, scheduleTrigger

## Schéma

```mermaid
flowchart TD
  n0["Compilation mensuelle"]
  n1["Lister fichiers du dossier (Drive)"]
  n2["Télécharger chaque fichier (Drive)"]
  n3["Extraire données Excel (Extract from File)"]
  n4["Compiler les indicateurs (Code)"]
  n5["Centraliser dans Sheets"]
  n6["Générer rapport accréditation (PDFMonkey)"]
  n7["Envoyer pour validation (Email)"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n4 --> n5
  n4 --> n6
  n6 --> n7
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
