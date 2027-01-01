# install.ps1 - installe ou complète la stack "marchés publics" (PowerShell + docker run, sans Compose)
# Usage :  powershell -ExecutionPolicy Bypass -File .\install.ps1
$ErrorActionPreference = "Continue"
$root = $PSScriptRoot

function Info($m) { Write-Host "[..] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[OK] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[!!] $m" -ForegroundColor Yellow }
function Fail($m) { Write-Host "[XX] $m" -ForegroundColor Red; exit 1 }
function WriteUtf8($path, $text) {
    [System.IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding $false))
}

docker info *> $null
if ($LASTEXITCODE -ne 0) { Fail "Docker ne répond pas. Lance Docker Desktop, attends qu'il soit prêt, puis relance ce script." }

$cfg = Get-Content "$root\config.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$i = $cfg.infra
$a = $cfg.app
$pg = $i.postgres_container
$n8n = $i.n8n_container
$pw = $i.postgres_password
$reseau = $i.reseau
$tmp = Join-Path $env:TEMP "marches-install"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

if ($pw -eq "change_moi") { Warn "Mot de passe Postgres par défaut dans config.json : change-le avant la première installation." }
if ($i.n8n_encryption_key -like "change_*") { Warn "Clé de chiffrement n8n par défaut dans config.json : change-la et garde-la précieusement." }

# 1. Réseau Docker -------------------------------------------------------------
$reseaux = @(docker network ls --format "{{.Name}}")
if ($reseaux -notcontains $reseau) {
    docker network create $reseau | Out-Null
    Ok "Réseau $reseau créé"
} else { Ok "Réseau $reseau déjà présent" }

# 2. Postgres + pgvector ---------------------------------------------------------
$existants = @(docker ps -a --format "{{.Names}}")
if ($existants -notcontains $pg) {
    Info "Création du conteneur $pg ($($i.postgres_image))"
    docker run -d --name $pg --network $reseau `
        -e POSTGRES_USER=postgres -e "POSTGRES_PASSWORD=$pw" -e POSTGRES_DB=n8n `
        -p 5432:5432 -v "$($i.postgres_volume):/var/lib/postgresql" `
        --restart unless-stopped $i.postgres_image | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "Impossible de créer le conteneur Postgres (nom ou port 5432 déjà pris ?)." }
} else {
    docker start $pg *> $null
    docker network connect $reseau $pg 2>$null | Out-Null
    Ok "Conteneur $pg déjà présent"
}

Info "Attente de Postgres..."
$pret = $false
for ($k = 0; $k -lt 60; $k++) {
    docker exec $pg pg_isready -U postgres *> $null
    if ($LASTEXITCODE -eq 0) { $pret = $true; break }
    Start-Sleep -Seconds 2
}
if (-not $pret) { Fail "Postgres ne démarre pas. Regarde : docker logs $pg" }
Ok "Postgres prêt"

$ext = docker exec $pg psql -U postgres -tAc "SELECT count(*) FROM pg_available_extensions WHERE name='vector'"
if ("$ext".Trim() -ne "1") {
    Fail "Ce Postgres n'a pas pgvector. Supprime le conteneur $pg (docker rm -f $pg) et son volume, puis relance : l'image doit être pgvector/pgvector:pg18."
}
Ok "pgvector disponible"

function Ensure-Db($db) {
    $e = docker exec $pg psql -U postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$db'"
    if ("$e".Trim() -ne "1") {
        docker exec $pg psql -U postgres -c "CREATE DATABASE $db;" | Out-Null
        Ok "Base $db créée"
    } else { Ok "Base $db déjà présente" }
}
Ensure-Db "n8n"
Ensure-Db "vecteurs"

# 3. Schéma + configuration ---------------------------------------------------
$sql = (Get-Content "$root\sql\01-schema.sql" -Raw -Encoding UTF8).Replace("__DIM__", [string]$a.dimension_embedding)
WriteUtf8 "$tmp\01-schema.sql" $sql
docker cp "$tmp\01-schema.sql" "${pg}:/tmp/01-schema.sql" | Out-Null
docker exec $pg psql -U postgres -d vecteurs -v ON_ERROR_STOP=1 -q -f /tmp/01-schema.sql
if ($LASTEXITCODE -ne 0) { Fail "Échec de la création du schéma." }
Ok "Schéma créé (vecteurs de dimension $($a.dimension_embedding))"

$appJson = $a | ConvertTo-Json -Depth 10 -Compress
$sqlCfg = "INSERT INTO config (cle, valeur) VALUES ('main', `$cfgtag`$$appJson`$cfgtag`$::jsonb) ON CONFLICT (cle) DO UPDATE SET valeur = EXCLUDED.valeur, maj_le = now();"
WriteUtf8 "$tmp\02-config.sql" $sqlCfg
docker cp "$tmp\02-config.sql" "${pg}:/tmp/02-config.sql" | Out-Null
docker exec $pg psql -U postgres -d vecteurs -v ON_ERROR_STOP=1 -q -f /tmp/02-config.sql
if ($LASTEXITCODE -ne 0) { Fail "Échec de l'enregistrement de la configuration." }
Ok "Configuration enregistrée dans la table config"

# 4. n8n ----------------------------------------------------------------------
if ($existants -notcontains $n8n) {
    Info "Création du conteneur $n8n"
    docker run -d --name $n8n --network $reseau -p "$($i.n8n_port):5678" `
        -e DB_TYPE=postgresdb -e "DB_POSTGRESDB_HOST=$pg" -e DB_POSTGRESDB_PORT=5432 `
        -e DB_POSTGRESDB_DATABASE=n8n -e DB_POSTGRESDB_USER=postgres -e "DB_POSTGRESDB_PASSWORD=$pw" `
        -e "N8N_ENCRYPTION_KEY=$($i.n8n_encryption_key)" -e N8N_PAYLOAD_SIZE_MAX=64 `
        -e "GENERIC_TIMEZONE=$($i.fuseau)" -e "TZ=$($i.fuseau)" `
        -v n8n_data:/home/node/.n8n --restart unless-stopped docker.n8n.io/n8nio/n8n | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "Impossible de créer le conteneur n8n." }
} else {
    docker start $n8n *> $null
    docker network connect $reseau $n8n 2>$null | Out-Null
    Ok "Conteneur $n8n déjà présent"
}

Info "Attente de n8n..."
$pret = $false
for ($k = 0; $k -lt 60; $k++) {
    try {
        $r = Invoke-WebRequest -UseBasicParsing "http://localhost:$($i.n8n_port)/healthz" -TimeoutSec 3
        if ($r.StatusCode -eq 200) { $pret = $true; break }
    } catch { }
    Start-Sleep -Seconds 3
}
if (-not $pret) { Warn "n8n ne répond pas encore sur le port $($i.n8n_port) (docker logs $n8n)." } else { Ok "n8n prêt" }

# 5. Import du credential Postgres et des workflows ------------------------------
$cred = @(@{
    id = "pgMarchesCred01"; name = "Postgres marches"; type = "postgres"
    data = @{ host = $pg; port = 5432; database = "vecteurs"; user = "postgres"; password = $pw
              ssl = "disable"; maxConnections = 10; allowUnauthorizedCerts = $false; sshTunnel = $false }
})
WriteUtf8 "$tmp\credentials.json" (ConvertTo-Json -InputObject $cred -Depth 6)
docker cp "$tmp\credentials.json" "${n8n}:/tmp/marches-credentials.json" | Out-Null
docker exec $n8n n8n import:credentials --input=/tmp/marches-credentials.json
$credOk = ($LASTEXITCODE -eq 0)
docker exec $n8n rm -f /tmp/marches-credentials.json | Out-Null
Remove-Item "$tmp\credentials.json" -Force -ErrorAction SilentlyContinue

docker exec $n8n rm -rf /tmp/marches-workflows | Out-Null
docker cp "$root\workflows\." "${n8n}:/tmp/marches-workflows" | Out-Null
docker exec $n8n n8n import:workflow --separate --input=/tmp/marches-workflows
$wfOk = ($LASTEXITCODE -eq 0)

if ($credOk -and $wfOk) {
    Ok "Credential Postgres et 4 workflows importés dans n8n"
} else {
    Warn "Import automatique incomplet. Fais-le à la main dans n8n :"
    Warn "  - Credentials > Create > Postgres : host $pg, port 5432, base vecteurs, user postgres, mot de passe, SSL désactivé"
    Warn "  - Workflows > Import from file : les 4 fichiers du dossier workflows\ (puis choisis ce credential dans les nœuds Postgres)"
}

# 6. Adminer (optionnel) -----------------------------------------------------------
if ($i.adminer) {
    $existants = @(docker ps -a --format "{{.Names}}")
    if ($existants -notcontains "adminer") {
        docker run -d --name adminer --network $reseau -p "$($i.adminer_port):8080" --restart unless-stopped adminer | Out-Null
        Ok "Adminer disponible sur http://localhost:$($i.adminer_port)"
    } else { docker start adminer *> $null; Ok "Adminer déjà présent" }
}

# 7. Vérification des modèles Ollama -------------------------------------------------
if (Get-Command ollama -ErrorAction SilentlyContinue) {
    $liste = (ollama list) -join "`n"
    foreach ($m in @($a.modele_embedding, $a.modele_texte, $a.decision.modele)) {
        if ($liste -notmatch [regex]::Escape($m)) { Warn "Modèle '$m' introuvable dans 'ollama list' : corrige config.json (puis relance ce script) ou fais 'ollama pull $m'." }
    }
} else { Warn "Commande 'ollama' introuvable : vérifie toi-même que les noms de modèles de config.json existent." }

Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ""
Ok "Installation terminée."
Write-Host "Suite :" -ForegroundColor White
Write-Host "  1. Ouvre http://localhost:$($i.n8n_port), crée ton compte si c'est la première fois."
Write-Host "  2. Ouvre chacun des 4 workflows 'Marches - ...' et passe l'interrupteur sur Active (en haut à droite)."
Write-Host "  3. Teste avec :  powershell -ExecutionPolicy Bypass -File .\test.ps1"
