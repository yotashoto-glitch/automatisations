# Enrichissement de leads avec quota d'API

Complète une liste d'entreprises avec un site web, un contact RH, un email et un téléphone, en respectant un quota mensuel sur les API payantes. Tourne par lots, toutes les 3 heures.

## Fonctionnement

1. Lecture des entreprises de la table **À enrichir** et du compteur d'utilisation Hunter du mois.
2. Calcul du quota disponible pour le lot en cours.
3. Recherche du domaine (Clearbit Autocomplete), puis du site web (Apify, recherche Google).
4. Recherche d'un contact RH (Apify, recherche de profils).
5. Recherche de l'email avec Hunter.io, uniquement si le quota, le site et le contact sont disponibles.
6. Récupération de la page du site et extraction du téléphone par expression régulière (au mieux).
7. Calcul d'un statut d'enrichissement, enregistrement dans **Leads qualifiés** et **Historique**, retrait de la table **À enrichir**, mise à jour du compteur Hunter.
8. Email de notification récapitulatif.

## Schéma

```mermaid
flowchart TD
  n0["1 - Declencheur (toutes les 3h)"]
  n1["2 - Config (cles API, quota)"]
  n2["3 - Data Table Get (A enrichir, tout)"]
  n3["4 - Data Table Get (Hunter Usage, mois courant)"]
  n4["5 - Calculer quota disponible pour ce run"]
  n5["6 - Clearbit Autocomplete (domaine)"]
  n6["7 - Extraire domaine Clearbit"]
  n7["8 - Apify Google Search (site web)"]
  n8["9 - Extraire URL Google + fusionner avec Clearbit"]
  n9["10 - Apify recherche contact RH (LinkedIn)"]
  n10["11 - Extraire contact RH"]
  n11["12 - Verifier eligibilite Hunter (quota+site+contact)"]
  n12["13 - IF Hunter possible"]
  n13["13a - Hunter.io (email)"]
  n14["13b - Extraire email"]
  n15["13c - Email non tente (quota ou donnees manquantes)"]
  n16["14 - Fusionner branches Hunter"]
  n17["15 - Recuperer page site web (best effort)"]
  n18["16 - Extraire telephone (regex, best effort)"]
  n19["17 - Calculer statut_enrichissement"]
  n20["18 - Data Table Insert (Leads qualifies)"]
  n21["19 - Data Table Upsert (Historique)"]
  n22["20 - Data Table Delete (retirer de A enrichir)"]
  n23["21 - Calculer compteur Hunter final (une fois)"]
  n24["22 - Data Table Upsert (Hunter Usage)"]
  n25["23 - Notification client"]
  n0 --> n1
  n1 --> n2
  n2 --> n3
  n3 --> n4
  n4 --> n5
  n5 --> n6
  n6 --> n7
  n7 --> n8
  n8 --> n9
  n9 --> n10
  n10 --> n11
  n11 --> n12
  n12 --> n13
  n12 --> n15
  n13 --> n14
  n14 --> n16
  n15 --> n16
  n16 --> n17
  n17 --> n18
  n18 --> n19
  n19 --> n20
  n20 --> n21
  n21 --> n22
  n22 --> n23
  n23 --> n24
  n24 --> n25
```

## Configuration

Dans le nœud **2 - Config (clés API, quota)** : clé Hunter, jeton Apify, identifiants des deux acteurs Apify utilisés et quota mensuel Hunter (40 par défaut). Quatre tables n8n (Data Tables) sont nécessaires : *À enrichir*, *Leads qualifiés*, *Historique*, *Hunter Usage*.

## Points de vigilance

- **Données personnelles.** Collecter et enrichir des contacts professionnels implique une base légale, l'information des personnes et un droit d'opposition (RGPD). Vérifier aussi les conditions d'utilisation des services de scraping employés.
- **Dépendances externes.** L'API Clearbit Autocomplete peut ne plus être disponible : à vérifier, et à remplacer si besoin.
- **Secrets.** Les clés saisies dans le nœud de configuration sont enregistrées dans le workflow : ne jamais publier une version contenant de vraies valeurs.

## Installation

1. Dans n8n : *Workflows* → *Import from file* → `workflow.json`.
2. Renseigner le nœud de configuration et créer les credentials indiqués ci-dessus.
3. Lancer une première exécution manuelle avec des données de test avant d'activer le workflow.
