# test.ps1 - envoie l'exemple fictif samples\exemple-ao.txt et attend la décision
# Usage :  powershell -ExecutionPolicy Bypass -File .\test.ps1
$ErrorActionPreference = "Stop"
$base = "http://localhost:5678/webhook"
$texte = Get-Content "$PSScriptRoot\samples\exemple-ao.txt" -Raw -Encoding UTF8
$json = @{ reference = "TEST-001"; titre = "Test - plateforme citoyenne"; texte = $texte } | ConvertTo-Json
Write-Host "Envoi de l'exemple..." -ForegroundColor Cyan
try {
    Invoke-RestMethod -Method Post -Uri "$base/marches-ingestion" -ContentType "application/json; charset=utf-8" -Body ([Text.Encoding]::UTF8.GetBytes($json)) | Out-Null
} catch {
    Write-Host "[XX] Webhook injoignable. Le workflow 'Marches - 1 Ingestion' est-il bien Active ?" -ForegroundColor Red
    exit 1
}
Write-Host "Reçu par n8n. Analyse en cours (embedding, extraction, décision) : patiente..." -ForegroundColor Cyan
for ($k = 0; $k -lt 60; $k++) {
    Start-Sleep -Seconds 15
    try { $liste = Invoke-RestMethod -Uri "$base/marches-liste" } catch { continue }
    $ligne = @($liste) | Where-Object { $_.reference -eq "TEST-001" } | Select-Object -First 1
    if ($ligne -and $ligne.statut -eq "analyse") {
        Write-Host "[OK] Terminé" -ForegroundColor Green
        $ligne | Format-List reference, titre, autorite, date_limite, montant_estime, decision, score, resume
        exit 0
    }
    Write-Host "  ... en cours ($($k * 15 + 15) s)"
}
Write-Host "[!!] Pas de résultat après 15 min. Regarde Executions dans n8n pour voir quel nœud bloque." -ForegroundColor Yellow
