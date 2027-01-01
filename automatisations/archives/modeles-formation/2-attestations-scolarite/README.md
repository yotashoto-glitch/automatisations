# Attestations de scolarité

Modèle à configurer avant usage.

**Briques n8n** : emailSend, googleSheets, httpRequest, webhook

## Schéma

```mermaid
flowchart TD
  n0["Demande reçue (Form/Webhook)"]
  n1["Vérifier statut étudiant (Sheets)"]
  n2["Étudiant en règle ?"]
  n3["Générer attestation (PDFMonkey)"]
  n4["Envoyer attestation (Email)"]
  n5["Notifier chef de département"]
  n6["Logger la demande (Sheets)"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n2 --> n5
  n3 --> n4
  n4 --> n6
```

## Installation

Importer `workflow.json` dans n8n, puis ajouter vos identifiants et remplacer les valeurs à compléter.
