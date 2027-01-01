# Paniers abandonnés et réactivation de clients inactifs

Deux parcours automatiques pour une boutique Shopify : relancer les paniers abandonnés, puis réactiver les clients sans activité depuis 60 jours. Canaux : email et WhatsApp (Meta Cloud API).

## Fonctionnement

**A. Panier abandonné.** Déclenché par un webhook (`POST /webhook/panier-abandonne`) envoyé par la boutique à la création d'un checkout.

| Délai | Action |
|---|---|
| 1 h | Email de relance |
| 24 h | Message WhatsApp |
| 72 h | Email final |

Avant chaque relance, le workflow interroge l'API Admin Shopify : dès que la commande est payée, la séquence s'arrête.

**B. Clients inactifs.** Chaque jour à 9 h, le workflow récupère les clients sans activité depuis 60 jours et les traite un par un : email de réactivation s'il existe une adresse, message WhatsApp sinon, avec une pause d'une seconde entre deux envois.

## Schéma

```mermaid
flowchart TD
  n0["Config client"]
  n1["Webhook panier abandonne"]
  n2["Normaliser donnees checkout"]
  n3["Attendre 1h"]
  n4["Verifier paiement #1"]
  n5["Paye ? #1"]
  n6["Fin - Paye #1"]
  n7["Email relance J+1h"]
  n8["Attendre 23h (total J+24h)"]
  n9["Verifier paiement #2"]
  n10["Paye ? #2"]
  n11["Fin - Paye #2"]
  n12["WhatsApp relance J+24h"]
  n13["Attendre 48h (total J+72h)"]
  n14["Verifier paiement #3"]
  n15["Paye ? #3"]
  n16["Fin - Paye #3"]
  n17["Email final J+72h"]
  n18["Planif quotidienne 9h"]
  n19["Clients inactifs 60j+"]
  n20["Extraire liste clients"]
  n21["Boucle clients (1 par 1)"]
  n22["A un email ?"]
  n23["Email winback"]
  n24["WhatsApp winback"]
  n25["Attendre 1s (rate limit)"]
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n4 --> n5
  n5 --> n6
  n5 --> n7
  n7 --> n8
  n8 --> n9
  n9 --> n10
  n10 --> n11
  n10 --> n12
  n12 --> n13
  n13 --> n14
  n14 --> n15
  n15 --> n16
  n15 --> n17
  n18 --> n19
  n19 --> n20
  n20 --> n21
  n21 --> n22
  n22 --> n23
  n22 --> n24
  n23 --> n25
  n24 --> n25
  n25 --> n21
```

## Configuration

Tout se règle dans le nœud **Config client**, seul endroit à modifier pour dupliquer le workflow chez un autre client.

| Champ | Rôle |
|---|---|
| `store_domain` | Domaine de la boutique (ex. `maboutique.myshopify.com`) |
| `shopify_api_token` | Jeton de l'API Admin Shopify |
| `whatsapp_phone_id`, `whatsapp_token` | Identifiant du numéro et jeton de la Cloud API WhatsApp |
| `discount_code` | Code promo cité dans les messages (exemple : `REVIENS10`) |
| `sender_email` | Adresse d'expédition |

Il faut aussi un credential SMTP pour les nœuds d'envoi d'email.

## Points de vigilance

- **Consentement.** Les relances commerciales supposent un consentement valable (RGPD). Côté WhatsApp, les messages initiés par l'entreprise exigent un opt-in et, hors fenêtre de 24 h, des modèles de message approuvés par Meta.
- **Versions d'API figées** dans les URLs (Shopify `2024-01`, Graph API `v19.0`) : vérifier qu'elles sont toujours supportées et les mettre à jour.
- **Jetons.** Les valeurs du nœud de configuration sont enregistrées dans le workflow : ne jamais exporter ni publier une version contenant de vraies valeurs. En production, préférer les credentials n8n.
- **Statut.** Workflow de démonstration, à valider sur une boutique de test.

## Installation

1. Dans n8n : *Workflows* → *Import from file* → `workflow.json`.
2. Renseigner le nœud de configuration et créer les credentials indiqués ci-dessus.
3. Lancer une première exécution manuelle avec des données de test avant d'activer le workflow.
