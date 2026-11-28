# Checks that the running backend serves the legal copy listed in legal-copy/published-legal-copy.json.
# Warn-only: it never stops the demo. Flyway applies new legal migrations when the backend starts;
# this script confirms the result and explains what to do when a row was skipped.
# Windows PowerShell 5.1 compatible. Keep this file ASCII-only.
param(
    [string]$ApiBase = 'http://127.0.0.1:8081',
    [int]$WaitSeconds = 180
)

$ErrorActionPreference = 'Stop'
$backendDir = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$publishedPath = Join-Path $backendDir 'legal-copy\published-legal-copy.json'
if (-not (Test-Path $publishedPath)) {
    Write-Host "[WARN] Legal copy check skipped: $publishedPath is missing."
    exit 0
}

$published = [System.IO.File]::ReadAllText($publishedPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$expected = $published.version
Write-Host ''
Write-Host "Checking legal copy $expected on $ApiBase ..."

function Get-LegalDoc([string]$slug) {
    try {
        $response = Invoke-WebRequest -UseBasicParsing -Uri "$ApiBase/api/v1/legal-documents/$slug" -TimeoutSec 10
        $json = [System.Text.Encoding]::UTF8.GetString($response.RawContentStream.ToArray()) | ConvertFrom-Json
        return @{ Status = [int]$response.StatusCode; Doc = $json.data }
    } catch [System.Net.WebException] {
        if ($_.Exception.Response) { return @{ Status = [int]$_.Exception.Response.StatusCode; Doc = $null } }
        return @{ Status = 0; Doc = $null }
    }
}

# The backend container has no health check, so wait until the API answers.
$first = $published.documents[0].slug
$deadline = (Get-Date).AddSeconds($WaitSeconds)
do {
    $probe = Get-LegalDoc $first
    if ($probe.Status -ne 0 -and $probe.Status -lt 500) { break }
    Start-Sleep -Seconds 3
} while ((Get-Date) -lt $deadline)
if ($probe.Status -eq 0 -or $probe.Status -ge 500) {
    Write-Host "[WARN] Backend API did not answer within $WaitSeconds s. Rerun later: powershell -File launchers\demo\verify-legal-copy.ps1"
    exit 0
}

$ok = 0
$outdated = @()
$missing = @()
foreach ($doc in $published.documents) {
    $result = Get-LegalDoc $doc.slug
    if ($result.Status -eq 200 -and $result.Doc.version -eq $expected) {
        $ok++
    } elseif ($result.Status -eq 200) {
        $outdated += "$($doc.slug) ($($result.Doc.version))"
    } else {
        $missing += "$($doc.slug) (HTTP $($result.Status))"
    }
}

$stillActive = @()
foreach ($slug in $published.retired) {
    if ((Get-LegalDoc $slug).Status -eq 200) { $stillActive += $slug }
}

if ($outdated.Count -eq 0 -and $missing.Count -eq 0 -and $stillActive.Count -eq 0) {
    Write-Host "[OK] Legal copy: $ok/$($published.documents.Count) documents serve $expected; retired duplicates are hidden."
} else {
    if ($outdated.Count -gt 0) {
        Write-Host "[WARN] $($outdated.Count) documents still serve an older version:"
        $outdated | ForEach-Object { Write-Host "       - $_" }
        Write-Host '       Either the running backend image predates V73 (rerun this launcher to rebuild it),'
        Write-Host '       or Flyway kept rows an Admin edited by hand (see the legal migration WARNING in the backend log).'
        Write-Host '       To overwrite them deliberately, run scripts\sql\seed-legal-documents.sql (see scripts\sql\README-legal-documents.md).'
    }
    if ($missing.Count -gt 0) {
        Write-Host "[WARN] These documents are not published: $($missing -join ', ')"
        Write-Host '       A fresh database has no legal content until you run scripts\sql\seed-legal-documents.sql once.'
    }
    if ($stillActive.Count -gt 0) {
        Write-Host "[WARN] Retired duplicates are still public: $($stillActive -join ', ')"
    }
}

# Driver Web and the marketing site show a bundled copy when the API cannot be reached; warn if it is stale.
$frontendDir = Join-Path $backendDir '..\..\chargeops-frontend'
$bundled = @(
    @{ Name = 'Driver app'; Path = 'chargeops-driver-mobile\src\content\legalCopy.generated.ts' },
    @{ Name = 'Marketing site'; Path = 'chargeops-marketing\lib\legalCopy.generated.ts' }
)
foreach ($item in $bundled) {
    $path = Join-Path $frontendDir $item.Path
    if (-not (Test-Path $path)) { continue }
    $text = [System.IO.File]::ReadAllText((Resolve-Path $path).Path, [System.Text.Encoding]::UTF8)
    if ($text -notmatch ('LEGAL_COPY_VERSION = [''"]' + [regex]::Escape($expected) + '[''"]')) {
        Write-Host "[WARN] $($item.Name) bundled legal copy is out of date. In chargeops-frontend run: node scripts/sync-legal-copy.mjs, then redeploy it."
    }
}
exit 0
