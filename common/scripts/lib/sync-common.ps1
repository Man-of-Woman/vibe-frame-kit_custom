# Common helper functions for sync-start.ps1 and sync-end.ps1
# Compatible with Windows PowerShell 5.1 and PowerShell 7+

Set-StrictMode -Version Latest

function Get-RepoRoot {
    $root = (& git rev-parse --show-toplevel 2>$null)
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($root)) {
        throw "Not inside a Git repository. Run 'git init' first."
    }
    return $root.Trim()
}

function Test-CloudSyncPath {
    param([Parameter(Mandatory = $true)][string]$Path)

    $riskyPatterns = @("OneDrive", "Google Drive", "Dropbox", "iCloudDrive")
    foreach ($pattern in $riskyPatterns) {
        if ($Path -match [regex]::Escape($pattern)) {
            Write-Host "[WARN] Project is inside '$pattern'. Cloud-synced folders can corrupt .git and lock files." -ForegroundColor Yellow
            Write-Host "       Recommended path: C:\dev\<project-name>" -ForegroundColor Yellow
            return $true
        }
    }
    return $false
}

function Get-EnvKeyList {
    param([Parameter(Mandatory = $true)][string]$FilePath)

    if (-not (Test-Path -LiteralPath $FilePath)) {
        return @()
    }

    $keys = New-Object System.Collections.Generic.List[string]
    foreach ($line in (Get-Content -LiteralPath $FilePath -Encoding UTF8)) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed) -or $trimmed.StartsWith("#")) {
            continue
        }
        $eqIndex = $trimmed.IndexOf("=")
        if ($eqIndex -gt 0) {
            $key = $trimmed.Substring(0, $eqIndex).Trim()
            if (-not [string]::IsNullOrWhiteSpace($key)) {
                $keys.Add($key)
            }
        }
    }
    return $keys.ToArray()
}

function Test-EnvConsistency {
    param(
        [Parameter(Mandatory = $true)][string]$RepoRoot,
        [switch]$InitEnv
    )

    $examplePath = Join-Path $RepoRoot ".env.example"
    $envPath = Join-Path $RepoRoot ".env"

    if (-not (Test-Path -LiteralPath $examplePath)) {
        Write-Host "[INFO] .env.example not found. Skipping env check." -ForegroundColor DarkGray
        return $true
    }

    if (-not (Test-Path -LiteralPath $envPath)) {
        if ($InitEnv) {
            Copy-Item -LiteralPath $examplePath -Destination $envPath
            Write-Host "[WARN] Created .env from .env.example. Fill in real secret values in .env before running the app." -ForegroundColor Yellow
            return $false
        }
        Write-Host "[WARN] .env file is missing! Copy .env.example to .env (or run with -InitEnv) and fill in real values." -ForegroundColor Yellow
        return $false
    }

    $requiredKeys = @(Get-EnvKeyList -FilePath $examplePath)
    $currentKeys = @(Get-EnvKeyList -FilePath $envPath)

    $missing = @($requiredKeys | Where-Object { $_ -notin $currentKeys })
    if ($missing.Count -gt 0) {
        Write-Host "[WARN] Missing keys in .env (present in .env.example):" -ForegroundColor Red
        foreach ($k in $missing) {
            Write-Host "       - $k" -ForegroundColor Red
        }
        return $false
    }

    Write-Host "[OK] .env contains all keys defined in .env.example ($($requiredKeys.Count) keys)." -ForegroundColor Green
    return $true
}

function Test-HasOriginRemote {
    $remotes = @(& git remote 2>$null)
    if ($LASTEXITCODE -ne 0) {
        return $false
    }
    return ($remotes -contains "origin")
}

function Find-SensitiveChanges {
    $statusLines = (& git status --porcelain 2>$null)
    if ($LASTEXITCODE -ne 0 -or -not $statusLines) {
        return @()
    }

    $blocked = New-Object System.Collections.Generic.List[string]
    foreach ($line in $statusLines) {
        if ($line.Length -lt 4) { continue }
        $file = $line.Substring(3).Trim().Trim('"')
        $leaf = Split-Path $file -Leaf
        if (($leaf -eq ".env") -or ($leaf -like ".env.*" -and $leaf -ne ".env.example") -or ($leaf -like "*.pem") -or ($leaf -like "*.key") -or ($leaf -like "*.p12")) {
            $blocked.Add($file)
        }
    }
    return $blocked.ToArray()
}
