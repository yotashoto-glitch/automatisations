# send-pdf.ps1 - envoie un PDF d'appel d'offres au workflow d'ingestion
# Usage :  powershell -ExecutionPolicy Bypass -File .\send-pdf.ps1 -Fichier "C:\ao\dossier.pdf" -Reference "AO-2027-014" -Titre "Plateforme citoyenne"
param(
    [Parameter(Mandatory = $true)][string]$Fichier,
    [string]$Reference = "",
    [string]$Titre = "",
    [string]$Autorite = "",
    [string]$DateLimite = "",
    [string]$Url = "http://localhost:5678/webhook/marches-ingestion"
)
if (-not (Test-Path $Fichier)) { Write-Host "[XX] Fichier introuvable : $Fichier" -ForegroundColor Red; exit 1 }
$args2 = @("-s", "-S", "-X", "POST", $Url, "-F", "file=@$Fichier")
if ($Reference)  { $args2 += @("-F", "reference=$Reference") }
if ($Titre)      { $args2 += @("-F", "titre=$Titre") }
if ($Autorite)   { $args2 += @("-F", "autorite=$Autorite") }
if ($DateLimite) { $args2 += @("-F", "date_limite=$DateLimite") }
& curl.exe @args2
Write-Host ""
Write-Host "Envoyé. Le traitement tourne en arrière-plan (plusieurs minutes sur CPU). Résultats : http://localhost:5678/webhook/marches-liste"
