#Requires -Version 5.1
<#
.SYNOPSIS
    Sets up GitNexus conversation visualization on Windows using Docker.

.DESCRIPTION
    Checks prerequisites (Docker Desktop, Git), starts the GitNexus server and
    web UI via docker compose, and opens the visualization in the default browser.

.EXAMPLE
    # Run from the repo root in an elevated PowerShell prompt:
    Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
    .\scripts\setup-windows.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Write-Step([string]$msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok([string]$msg)   { Write-Host "    OK  $msg" -ForegroundColor Green }
function Write-Fail([string]$msg) { Write-Host "    ERR $msg" -ForegroundColor Red; exit 1 }

# ---------------------------------------------------------------------------
# 1. Verify we are at the repo root
# ---------------------------------------------------------------------------
Write-Step "Checking working directory"
if (-not (Test-Path "docker-compose.yaml")) {
    Write-Fail "Run this script from the GitNexus repo root (the folder that contains docker-compose.yaml)."
}
Write-Ok "docker-compose.yaml found"

# ---------------------------------------------------------------------------
# 2. Check Docker
# ---------------------------------------------------------------------------
Write-Step "Checking Docker"
$dockerVersion = docker version --format '{{.Server.Version}}' 2>$null
if (-not $dockerVersion) {
    Write-Fail "Docker is not running or not installed.`nInstall Docker Desktop from https://www.docker.com/products/docker-desktop/ and ensure it is started."
}
Write-Ok "Docker $dockerVersion"

# ---------------------------------------------------------------------------
# 3. Check docker compose (v2 plugin)
# ---------------------------------------------------------------------------
Write-Step "Checking docker compose"
$composeVersion = docker compose version --short 2>$null
if (-not $composeVersion) {
    Write-Fail "docker compose v2 not found. Update Docker Desktop to a recent version."
}
Write-Ok "docker compose $composeVersion"

# ---------------------------------------------------------------------------
# 4. Pull latest images
# ---------------------------------------------------------------------------
Write-Step "Pulling latest GitNexus images (this may take a minute on first run)"
docker compose pull
if ($LASTEXITCODE -ne 0) { Write-Fail "Image pull failed." }

# ---------------------------------------------------------------------------
# 5. Start services
# ---------------------------------------------------------------------------
Write-Step "Starting gitnexus-server and gitnexus-web"
docker compose up -d
if ($LASTEXITCODE -ne 0) { Write-Fail "docker compose up failed." }

# ---------------------------------------------------------------------------
# 6. Wait for health checks
# ---------------------------------------------------------------------------
Write-Step "Waiting for services to become healthy (up to 60 s)"
$deadline = (Get-Date).AddSeconds(60)
$allHealthy = $false
while ((Get-Date) -lt $deadline) {
    $serverState = docker inspect --format '{{.State.Health.Status}}' gitnexus-server 2>$null
    $webState    = docker inspect --format '{{.State.Health.Status}}' gitnexus-web    2>$null
    if ($serverState -eq 'healthy' -and $webState -eq 'healthy') {
        $allHealthy = $true
        break
    }
    Start-Sleep -Seconds 3
    Write-Host "    server: $serverState  |  web: $webState" -ForegroundColor DarkGray
}

if (-not $allHealthy) {
    Write-Host "`n    Services did not become healthy within 60 s." -ForegroundColor Yellow
    Write-Host "    Check logs with:  docker compose logs" -ForegroundColor Yellow
} else {
    Write-Ok "Both services are healthy"
}

# ---------------------------------------------------------------------------
# 7. Open browser
# ---------------------------------------------------------------------------
Write-Step "Opening visualization in default browser"
Start-Process "http://localhost:4173"

Write-Host @"

Done! GitNexus is running:
  Web UI   ->  http://localhost:4173
  API      ->  http://localhost:4747

To index a repository, open a new PowerShell window, go to the repo folder, and run:
  npx gitnexus@latest analyze

To stop the services:
  docker compose down
"@ -ForegroundColor Green
