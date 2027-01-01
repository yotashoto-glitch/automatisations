# Pipeline marchés publics (n8n + Postgres/pgvector + Ollama)

Un appel d'offres (PDF ou texte) entre dans le pipeline et ressort avec ses critères extraits, un résumé, une décision **GO / A_VOIR / NO_GO** et un score. Tout tourne en local avec Docker Desktop (commandes `docker run`, sans Compose) et des modèles Ollama : aucun document ne quitte la machine.

## Contenu du dossier

| Fichier | Rôle |
|---|---|
| `config.json` | **Seul fichier à éditer** : mots de passe, noms de modèles, profil de l'entreprise, seuils, prompts |
| `install.ps1` | Crée le réseau, Postgres + pgvector, n8n, Adminer, les tables, la configuration, et importe les workflows |
| `test.ps1` | Envoie un appel d'offres fictif et attend le résultat |
| `send-pdf.ps1` | Envoie un vrai PDF |
| `backup.ps1` | Sauvegarde les bases `vecteurs` et `n8n` |
| `sql/01-schema.sql` | Tables `appels_offres`, `chunks` (vecteurs), `config` et vue `v_opportunites` |
| `workflows/` | Les 4 workflows n8n décrits ci-dessous |
| `samples/` | Document d'exemple **fictif** |

## Fonctionnement

```
PDF/texte -> extraction du texte -> découpage -> embeddings -> pgvector
          -> extraction des critères (modèle de texte, sortie JSON)
          -> pré-analyse par règles (profil de l'entreprise)
          -> décision (Laya) -> base de données + alerte Telegram
```

**Laya** est un modèle de décision open source (Convai Innovations), appelé ici via Ollama ou une API compatible OpenAI (voir le projet [tri d'emails d'assurance](../tri-emails-assurance/) pour son usage détaillé). Il ne lit jamais le PDF : il reçoit des champs structurés (secteur, montant, date limite, exigences) et le profil de l'entreprise. La décision finale est celle de Laya, sauf règle bloquante (date limite dépassée = NO_GO). Si Laya ne répond pas, la décision retombe sur le score des règles (seuils `seuil_go` et `seuil_a_voir`) et le champ `motifs.source_decision` vaut `regles` au lieu de `laya`.

| Workflow | Déclencheur | Usage |
|---|---|---|
| 1 Ingestion et décision | `POST /webhook/marches-ingestion` | Analyse un PDF ou un texte |
| 2 Collecte RSS | Toutes les 6 h + lancement manuel | Récupère les nouveaux avis des flux RSS listés dans `config.json` |
| 3 Recherche et brouillon | `POST /webhook/marches-question` | Répond à une question ou rédige un brouillon à partir des documents indexés |
| 4 Liste des opportunités | `GET /webhook/marches-liste` | Liste triée (GO d'abord) |

## Installation

1. **Éditer `config.json`** : dans `infra`, changer `postgres_password` et `n8n_encryption_key` ; dans `app`, indiquer les noms exacts des modèles (tels qu'affichés par `ollama list`) et la dimension du modèle d'embedding.
2. Dans PowerShell, depuis ce dossier :
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1
   ```
   Le script peut être relancé sans risque : il réutilise ce qui existe (conteneurs `postgres` et `n8n`, réseau `reseau-n8n`).
3. Ouvrir `http://localhost:5678`, créer le compte n8n si besoin, puis **activer les 4 workflows** « Marches - … » (interrupteur *Active*).
4. Tester :
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\test.ps1
   ```
   Sur CPU, compter plusieurs minutes : l'extraction par le modèle de texte est l'étape la plus lente.

Si l'import automatique échoue, le script l'indique : créer à la main le credential Postgres (hôte `postgres`, port 5432, base `vecteurs`, utilisateur `postgres`, SSL désactivé) et importer les 4 fichiers de `workflows\` avec *Import from file*.

## Utilisation

**Envoyer un PDF**
```powershell
.\send-pdf.ps1 -Fichier "C:\ao\dossier.pdf" -Reference "AO-2027-014" -Titre "Plateforme citoyenne" -DateLimite "2027-02-15"
```
Seul `-Fichier` est obligatoire. Sans référence, elle est calculée automatiquement : un même document n'est pas traité deux fois.

**Voir les résultats** : `http://localhost:5678/webhook/marches-liste`, ou Adminer sur `http://localhost:8080` (système PostgreSQL, serveur `postgres`, utilisateur `postgres`, base `vecteurs`, vue `v_opportunites`).

**Interroger les documents indexés** (brouillon de réponse) :
```powershell
$b = @{ question = "Rédige la méthodologie en t'appuyant sur nos dossiers passés" } | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri http://localhost:5678/webhook/marches-question -ContentType "application/json; charset=utf-8" -Body ([Text.Encoding]::UTF8.GetBytes($b))
```
Ajouter `appel_id = 3` pour limiter la recherche à un seul appel d'offres.

**Collecte RSS** : renseigner `app.collecte.flux_rss` (liste d'URL) et éventuellement `mots_cles`, puis relancer `install.ps1`, qui réécrit la configuration en base. `max_par_execution` limite le nombre de documents analysés par passage pour ne pas saturer le processeur.

**Alertes Telegram** : dans le workflow 1, le nœud « Telegram alerte » est désactivé. Créer un bot avec @BotFather, ajouter le credential, renseigner le `chatId` et activer le nœud. Seuls GO et A_VOIR déclenchent un message.

## Régler la décision

Dans `config.json`, section `app.profil` : `secteurs_cibles`, `mots_cles_inclus` (bonus), `mots_cles_exclus` (malus), `zones` (vide = partout), `montant_min` / `montant_max` (0 = pas de limite) et `delai_min_jours`. Les trois prompts sont modifiables au même endroit. Après modification, relancer `install.ps1`. La configuration est stockée dans la table `config` (clé `main`) et relue à chaque exécution : aucune modification dans n8n n'est nécessaire.

Pour Laya, la valeur par défaut est un modèle Ollama (`decision.api = "ollama"`, `decision.url`, `decision.modele`). S'il est servi par une API compatible OpenAI, mettre `"api": "openai"` et renseigner `url` (et `cle_api` si besoin).

## Changer de modèle d'embedding

Les dimensions doivent correspondre (nomic-embed-text : 768, bge-m3 : 1024…). Après un changement, indiquer la nouvelle `dimension_embedding`, vider l'index, relancer `install.ps1` puis renvoyer les documents :
```powershell
docker exec postgres psql -U postgres -d vecteurs -c "DROP TABLE chunks;"
```

## Dépannage

| Symptôme | Cause probable |
|---|---|
| `host.docker.internal` ne répond pas | Ollama n'écoute que sur 127.0.0.1 : définir `OLLAMA_HOST=0.0.0.0` et redémarrer Ollama |
| `Dimension X différente de dimension_embedding` | Voir « Changer de modèle d'embedding » |
| Statut `en_cours` qui ne bouge pas | Un nœud a échoué : dans n8n > Executions, repérer le nœud en rouge |
| « Texte vide ou trop court » | PDF scanné (image) : passer par un OCR (par exemple ocrmypdf) ou envoyer le texte dans le champ `texte` |
| Extraction JSON échouée dans les motifs | Le modèle de texte est trop petit ou ne respecte pas le format : essayer un modèle plus capable |
| Le webhook répond 404 | Le workflow n'est pas *Active* (l'URL `/webhook-test/` ne sert qu'au bouton *Execute workflow*) |
| Machine qui ralentit | Définir `OLLAMA_MAX_LOADED_MODELS=1` et baisser `collecte.max_par_execution` |

## Limites à connaître

- Pas d'OCR intégré : seuls les PDF contenant du texte sont lus.
- La collecte RSS ne lit que le titre et le résumé du flux, sauf si le lien pointe directement vers un PDF.
- Les montants et les dates sont extraits par un petit modèle : toujours vérifier avant de s'engager sur un dossier.
- `backup.ps1` peut être planifié avec le Planificateur de tâches Windows. Conserver une copie de `n8n_encryption_key`.
- Les documents de `samples\` sont fictifs.
