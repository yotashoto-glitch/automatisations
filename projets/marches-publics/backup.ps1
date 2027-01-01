# backup.ps1 - sauvegarde les bases "vecteurs" et "n8n" dans .\backups (garde les 14 dernières)
# Usage :  powershell -ExecutionPolicy Bypass -File .\backup.ps1
$ErrorActionPreference = "Continue"
$cfg = Get-Content "$PSScriptRoot\config.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$pg = $cfg.infra.postgres_container
$dir = Join-Path $PSScriptRoot "backups"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$stamp = Get-Date -Format "yyyy-MM-dd_HHmm"

foreach ($db in @("vecteurs", "n8n")) {
    docker exec $pg pg_dump -U postgres -d $db -f "/tmp/$db.sql"
    if ($LASTEXITCODE -ne 0) { Write-Host "[XX] Sauvegarde de $db échouée" -ForegroundColor Red; continue }
    docker cp "${pg}:/tmp/$db.sql" "$dir\$db-$stamp.sql" | Out-Null
    docker exec $pg rm -f "/tmp/$db.sql" | Out-Null
    Write-Host "[OK] $dir\$db-$stamp.sql" -ForegroundColor Green
}

foreach ($db in @("vecteurs", "n8n")) {
    Get-ChildItem $dir -Filter "$db-*.sql" | Sort-Object LastWriteTime -Descending | Select-Object -Skip 14 | Remove-Item -Force
}
Write-Host "Pense à garder une copie de n8n_encryption_key (config.json) : sans elle, les credentials n8n restaurés sont illisibles."
