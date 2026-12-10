<#
.SYNOPSIS
    Run at the start of a work session on Desktop or Laptop.
    Pulls latest changes, checks .env consistency, detects dependency updates, and prints handoff.md.
#>
param(
    [switch]$SkipPull,
    [switch]$InitEnv
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "lib\sync-common.ps1")

Write-Host "=== Project Sync Start ===" -ForegroundColor Cyan

$repoRoot = Get-RepoRoot
Set-Location $repoRoot
Test-CloudSyncPath -Path $repoRoot | Out-Null

# 1. Check uncommitted local changes before pulling
$dirty = (& git status --porcelain)
if ($dirty) {
    Write-Host "[ERROR] Uncommitted local changes detected. Commit or stash them before syncing:" -ForegroundColor Red
    $dirty | ForEach-Object { Write-Host "        $_" -ForegroundColor Yellow }
    exit 1
}

# 2. Pull latest from origin if configured
if (-not $SkipPull) {
    if (Test-HasOriginRemote) {
        $branch = (& git rev-parse --abbrev-ref HEAD).Trim()
        Write-Host "[INFO] Pulling latest '$branch' with rebase..." -ForegroundColor Cyan
        & git pull --rebase origin $branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[ERROR] git pull --rebase failed. Resolve conflicts or run 'git rebase --abort'." -ForegroundColor Red
            exit 1
        }
        Write-Host "[OK] Repository is up to date." -ForegroundColor Green
    } else {
        Write-Host "[INFO] No 'origin' remote configured yet. Skipping git pull." -ForegroundColor Yellow
    }
} else {
    Write-Host "[INFO] -SkipPull specified. Skipping git pull." -ForegroundColor DarkGray
}

# 3. Verify .env against .env.example
Test-EnvConsistency -RepoRoot $repoRoot -InitEnv:$InitEnv | Out-Null

# 4. Remind about dependency installation if lockfiles exist
$depFiles = @(
    @{ File = "pnpm-lock.yaml"; Cmd = "pnpm install --frozen-lockfile" },
    @{ File = "package-lock.json"; Cmd = "npm ci" },
    @{ File = "uv.lock"; Cmd = "uv sync" },
    @{ File = "requirements.txt"; Cmd = "pip install -r requirements.txt" }
)
foreach ($dep in $depFiles) {
    if (Test-Path (Join-Path $repoRoot $dep.File)) {
        Write-Host "[INFO] Detected $($dep.File). If dependencies changed, run: $($dep.Cmd)" -ForegroundColor DarkCyan
    }
}

# 5. Print latest handoff summary
$handoffPath = Join-Path $repoRoot "docs\context\handoff.md"
if (Test-Path -LiteralPath $handoffPath) {
    Write-Host "`n--- Latest Handoff (docs/context/handoff.md) ---" -ForegroundColor Cyan
    Get-Content -LiteralPath $handoffPath -Encoding UTF8 | Select-Object -First 35 | ForEach-Object { Write-Host $_ }
    Write-Host "------------------------------------------------" -ForegroundColor Cyan
} else {
    Write-Host "[WARN] docs/context/handoff.md not found." -ForegroundColor Yellow
}

Write-Host "`n[DONE] Ready to work. Open your AI assistant and ask it to read docs/context/handoff.md." -ForegroundColor Green
