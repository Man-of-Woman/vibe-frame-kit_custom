<#
.SYNOPSIS
    Run at the end of a work session before switching PCs.
    Blocks accidental secret commits, checks handoff.md freshness, commits, and pushes.
#>
param(
    [string]$Message = "",
    [switch]$NoPush,
    [switch]$Force
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib\sync-common.ps1")

Write-Host "=== Project Sync End ===" -ForegroundColor Cyan

$repoRoot = Get-RepoRoot
Set-Location $repoRoot

# 1. Block accidental secret files
$sensitive = @(Find-SensitiveChanges)
if ($sensitive.Count -gt 0) {
    Write-Host "[ERROR] Sensitive files detected in git status. Add them to .gitignore before committing:" -ForegroundColor Red
    $sensitive | ForEach-Object { Write-Host "        - $_" -ForegroundColor Red }
    exit 1
}

# 2. Check if there are changes to commit
$changes = (& git status --porcelain)
if (-not $changes) {
    Write-Host "[INFO] Working tree is clean. Nothing to commit." -ForegroundColor Green
    if (-not $NoPush -and (Test-HasOriginRemote)) {
        $branch = (& git rev-parse --abbrev-ref HEAD).Trim()
        & git push origin $branch
    }
    exit 0
}

# 3. Check if handoff.md was updated recently (within last 12 hours)
$handoffPath = Join-Path $repoRoot "docs\context\handoff.md"
if ((Test-Path -LiteralPath $handoffPath) -and (-not $Force)) {
    $lastWrite = (Get-Item -LiteralPath $handoffPath).LastWriteTime
    $ageHours = ((Get-Date) - $lastWrite).TotalHours
    if ($ageHours -gt 12) {
        Write-Host "[WARN] docs/context/handoff.md was last modified $([math]::Round($ageHours, 1)) hours ago." -ForegroundColor Yellow
        $ans = Read-Host "Continue without updating handoff.md? (y/N)"
        if ($ans -notin @("y", "Y")) {
            Write-Host "[ABORTED] Update docs/context/handoff.md first, then run sync-end.ps1 again." -ForegroundColor Yellow
            exit 1
        }
    }
}

# 4. Show status and ask for commit message if omitted
Write-Host "[INFO] Changes to be committed:" -ForegroundColor Cyan
& git status --short

if ([string]::IsNullOrWhiteSpace($Message)) {
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm"
    $defaultMsg = "chore(sync): handoff from $env:COMPUTERNAME ($timestamp)"
    $inputMsg = Read-Host "Commit message (Enter for '$defaultMsg')"
    $Message = if ([string]::IsNullOrWhiteSpace($inputMsg)) { $defaultMsg } else { $inputMsg }
}

& git add -A
if ($LASTEXITCODE -ne 0) { exit 1 }

& git commit -m $Message
if ($LASTEXITCODE -ne 0) { exit 1 }

# 5. Push to origin
if (-not $NoPush) {
    if (Test-HasOriginRemote) {
        $branch = (& git rev-parse --abbrev-ref HEAD).Trim()
        Write-Host "[INFO] Pushing to origin/$branch..." -ForegroundColor Cyan
        & git push origin $branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[ERROR] git push failed. Pull/rebase or check network & credentials." -ForegroundColor Red
            exit 1
        }
        Write-Host "[OK] Pushed successfully. Safe to switch PCs." -ForegroundColor Green
    } else {
        Write-Host "[WARN] No 'origin' remote configured. Committed locally only." -ForegroundColor Yellow
    }
} else {
    Write-Host "[INFO] -NoPush specified. Committed locally only." -ForegroundColor DarkGray
}
