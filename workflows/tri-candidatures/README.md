# Tri de candidatures assisté par IA

Classe des candidatures à partir du CV et de la lettre de motivation, avec deux analyses indépendantes par un modèle Claude et un arbitrage lorsque les deux notes divergent. Le résultat est un rapport enregistré dans Google Sheets. **Il aide à trier, il ne décide pas.**

## Fonctionnement

1. Un formulaire n8n reçoit le nom, l'email, le poste visé, le CV, la lettre et une case de consentement à la recherche complémentaire en ligne.
2. Le texte du CV et de la lettre est extrait, puis normalisé.
3. **Si le candidat a consenti**, une recherche en ligne (SerpAPI, puis Apify) évalue la présence en ligne pertinente. Sinon, cette étape est ignorée.
4. Deux analyses Claude indépendantes (A « stricte », B) notent le dossier selon la grille du poste.
5. Si l'écart entre A et B dépasse le seuil (`seuilEcartArbitrage`, 15 par défaut), une troisième analyse arbitre.
6. Un rapport final est construit et enregistré dans Google Sheets.

## Schéma

```mermaid
flowchart TD
  n0["1. Réception candidature"]
  n1["2. Config Poste (grille + poids)"]
  n2["3a. Extraire texte CV"]
  n3["3b. Extraire texte Lettre"]
  n4["4. Normaliser Candidat"]
  n5["5. Consentement recherche en ligne ?"]
  n6["6. SerpAPI - Recherche candidat"]
  n7["7. Extraire URLs profils pertinents"]
  n8["8. Apify - Scraper profils"]
  n9["9. Score présence en ligne pertinente"]
  n10["5b. Pas de recherche (non consentant)"]
  n11["10. Fusionner (présence en ligne)"]
  n12["11. Analyse LLM A (stricte)"]
  n13["12. Analyse LLM B (indépendante)"]
  n14["13. Fusionner Analyses A + B"]
  n15["14. Comparer et détecter écart"]
  n16["15. Écart significatif ?"]
  n17["16. Analyse Arbitrale (Anthropic)"]
  n18["17. Fusionner résultat final"]
  n19["18. Construire Rapport Final"]
  n20["19. Enregistrer résultat (Google Sheets)"]
  n0 --> n1
  n1 --> n2
  n1 --> n3
  n2 --> n4
  n3 --> n4
  n4 --> n5
  n5 --> n6
  n5 --> n10
  n6 --> n7
  n7 --> n8
  n8 --> n9
  n9 --> n11
  n10 --> n11
  n11 --> n12
  n11 --> n13
  n12 --> n14
  n13 --> n14
  n14 --> n15
  n15 --> n16
  n16 --> n17
  n16 --> n18
  n17 --> n18
  n18 --> n19
  n19 --> n20
```

## Configuration

Dans le nœud **2. Config Poste (grille + poids)** :

| Champ | Exemple |
|---|---|
| `posteRef` | Chef de Projet Data |
| `jobKeywords` | data, SQL, Python, gestion de projet… |
| `criteresPonderation` | expérience 0,30 · compétences techniques 0,30 · lettre 0,15 · cohérence du parcours 0,10 · présence en ligne 0,15 |
| `seuilEcartArbitrage` | 15 |

Services requis : clé API Claude, SerpAPI, Apify, accès Google Sheets.

## Points de vigilance

- **Données personnelles.** Le traitement de candidatures et la recherche en ligne supposent une base légale, une information claire des candidats et une durée de conservation définie. À faire valider au regard du RGPD, en particulier pour les décisions automatisées (article 22).
- **Revue humaine obligatoire.** Chaque résultat doit être relu par une personne avant toute décision.
- **Biais.** Les notes d'un modèle de langage ne sont pas une mesure objective : contrôler régulièrement les résultats sur des dossiers connus.
- **Identifiants de modèles Claude** écrits dans les nœuds HTTP : à vérifier et mettre à jour.

## Installation

1. Dans n8n : *Workflows* → *Import from file* → `workflow.json`.
2. Renseigner le nœud de configuration et créer les credentials indiqués ci-dessus.
3. Lancer une première exécution manuelle avec des données de test avant d'activer le workflow.
