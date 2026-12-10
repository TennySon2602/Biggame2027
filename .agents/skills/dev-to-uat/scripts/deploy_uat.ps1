# ==============================================================================
# STAGE 4: UAT DEPLOY SCRIPT (Docker Compose UAT or Local UAT Mode + Healthcheck)
# ==============================================================================
param(
    [switch]$OpenTunnel
)

$ErrorActionPreference = "Stop"
$env:PATH = "$env:USERPROFILE\scoop\shims;$env:USERPROFILE\scoop\apps\nodejs-lts\current;$env:USERPROFILE\scoop\apps\nodejs-lts\current\bin;$env:PATH"
$RootDir = (Resolve-Path "$PSScriptRoot\..\..\..\..").Path
$RuntimeDir = "$RootDir\.uat_runtime"
if (-not (Test-Path $RuntimeDir)) { New-Item -ItemType Directory -Force -Path $RuntimeDir | Out-Null }

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  [UAT DEPLOY] CHRONOS REALM 2D - UAT ENVIRONMENT" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

# Check if Docker Desktop is installed AND running
$dockerAvailable = $false
if (Get-Command docker -ErrorAction SilentlyContinue) {
    try {
        docker info *> $null
        if ($LASTEXITCODE -eq 0) { $dockerAvailable = $true }
    } catch { $dockerAvailable = $false }
}

if ($dockerAvailable) {
    Write-Host "`n[Mode: DOCKER UAT] Deploying via docker-compose.uat.yml..." -ForegroundColor Yellow
    Push-Location $RootDir
    try {
        & docker compose -f docker-compose.uat.yml up -d --build
        if ($LASTEXITCODE -ne 0) { throw "Docker Compose UAT failed!" }
    } finally {
        Pop-Location
    }
} else {
    Write-Host "`n[Mode: LOCAL UAT] Docker khong chay -> khoi dong truc tiep Kotlin UAT (:8081) + Nuxt UAT (:3001)..." -ForegroundColor Yellow

    # Stop any previous local UAT processes
    $pidFile = "$RuntimeDir\uat_pids.json"
    if (Test-Path $pidFile) {
        try {
            $oldPids = Get-Content $pidFile | ConvertFrom-Json
            foreach ($p in @($oldPids.backendPid, $oldPids.portalPid)) {
                if ($p) { Stop-Process -Id $p -Force -ErrorAction SilentlyContinue }
            }
        } catch {}
    }

    # Find built Kotlin fat JAR
    $jarFile = Get-ChildItem "$RootDir\game-server\target\*-all.jar" -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $jarFile) {
        throw "Khong tim thay file JAR cua Kotlin backend. Hay chay build.ps1 truoc!"
    }

    # Start Kotlin Game Server on port 8081 (UAT)
    $backendLog = "$RuntimeDir\uat_backend.log"
    $backendErr = "$RuntimeDir\uat_backend.err.log"
    $env:SERVER_PORT = "8081"
    $env:APP_ENV = "UAT"
    $backendProc = Start-Process -FilePath "java" -ArgumentList "-jar", "`"$($jarFile.FullName)`"" -WorkingDirectory "$RootDir\game-server" -RedirectStandardOutput $backendLog -RedirectStandardError $backendErr -PassThru -WindowStyle Hidden
    Write-Host "  Started Kotlin UAT Server (PID=$($backendProc.Id)) on http://localhost:8081" -ForegroundColor Cyan

    # Start Nuxt.js built output on port 3001 (UAT)
    $nuxtEntry = "$RootDir\web-portal\.output\server\index.mjs"
    if (-not (Test-Path $nuxtEntry)) {
        throw "Khong tim thay build Nuxt tai $nuxtEntry. Hay chay build.ps1 truoc!"
    }
    $portalLog = "$RuntimeDir\uat_portal.log"
    $portalErr = "$RuntimeDir\uat_portal.err.log"
    $env:PORT = "3001"
    $env:HOST = "0.0.0.0"
    $env:NUXT_PUBLIC_API_BASE = "http://localhost:8081"
    $env:NUXT_PUBLIC_WS_BASE = "ws://localhost:8081"
    $portalProc = Start-Process -FilePath "node" -ArgumentList "`"$nuxtEntry`"" -WorkingDirectory "$RootDir\web-portal" -RedirectStandardOutput $portalLog -RedirectStandardError $portalErr -PassThru -WindowStyle Hidden
    Write-Host "  Started Nuxt.js UAT Portal (PID=$($portalProc.Id)) on http://localhost:3001" -ForegroundColor Cyan

    @{
        backendPid = $backendProc.Id
        portalPid  = $portalProc.Id
        deployedAt = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    } | ConvertTo-Json | Set-Content $pidFile
}

# Health Checks (wait up to 20 seconds)
Write-Host "`n[Healthcheck] Verifying UAT endpoints..." -ForegroundColor Yellow
$backendOk = $false
$portalOk = $false

for ($i = 1; $i -le 20; $i++) {
    if (-not $backendOk) {
        try {
            $res = Invoke-RestMethod -Uri "http://127.0.0.1:8081/health" -TimeoutSec 2
            if ($res.status -eq "UP") { $backendOk = $true; Write-Host "  OK: Kotlin UAT Healthcheck UP (env=$($res.env))" -ForegroundColor Green }
        } catch {}
    }
    if (-not $portalOk) {
        try {
            $resp = Invoke-WebRequest -Uri "http://127.0.0.1:3001" -UseBasicParsing -TimeoutSec 2
            if ($resp.StatusCode -eq 200) { $portalOk = $true; Write-Host "  OK: Nuxt.js UAT Portal HTTP 200" -ForegroundColor Green }
        } catch {}
    }
    if ($backendOk -and $portalOk) { break }
    Start-Sleep -Seconds 1
}

if (-not $backendOk) { throw "UAT Backend healthcheck failed! Check $RuntimeDir\uat_backend.err.log" }
if (-not $portalOk)  { throw "UAT Portal healthcheck failed! Check $RuntimeDir\uat_portal.err.log" }

Write-Host "`n=====================================================" -ForegroundColor Green
Write-Host "  [UAT READY FOR REVIEW / SIGN-OFF]" -ForegroundColor Green
Write-Host "  - Web Portal (Nuxt.js) : http://localhost:3001" -ForegroundColor White
Write-Host "  - Play Game (Embedded) : http://localhost:3001/play" -ForegroundColor White
Write-Host "  - Backend API (Kotlin) : http://localhost:8081/health" -ForegroundColor White
Write-Host "=====================================================" -ForegroundColor Green
exit 0
