# ==============================================================================
# STAGE 4: UAT DEPLOY SCRIPT (5 Microservices + SQL DB + Nuxt.js Portal)
# ==============================================================================
$ErrorActionPreference = "Stop"
$env:PATH = "$env:USERPROFILE\scoop\shims;$env:USERPROFILE\scoop\apps\nodejs-lts\current;$env:USERPROFILE\scoop\apps\nodejs-lts\current\bin;$env:PATH"
$RootDir = (Resolve-Path "$PSScriptRoot\..\..\..\..").Path
$RuntimeDir = "$RootDir\.uat_runtime"
if (-not (Test-Path $RuntimeDir)) { New-Item -ItemType Directory -Force -Path $RuntimeDir | Out-Null }

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  [UAT DEPLOY] CHRONOS REALM 2D - MICROSERVICES UAT" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

$dockerAvailable = $false
if (Get-Command docker -ErrorAction SilentlyContinue) {
    try {
        docker info *> $null
        if ($LASTEXITCODE -eq 0) { $dockerAvailable = $true }
    } catch { $dockerAvailable = $false }
}

if ($dockerAvailable) {
    Write-Host "`n[Mode: DOCKER UAT] Deploying Postgres + Redis + 5 Microservices + Nuxt via docker-compose.uat.yml..." -ForegroundColor Yellow
    Push-Location $RootDir
    try {
        & docker compose -f docker-compose.uat.yml up -d --build
        if ($LASTEXITCODE -ne 0) { throw "Docker Compose UAT failed!" }
    } finally {
        Pop-Location
    }
} else {
    Write-Host "`n[Mode: LOCAL UAT] Khoi dong 5 Microservices (:8081..8085) + SQL DB (:9092) + Nuxt (:3001)..." -ForegroundColor Yellow

    # Stop previous local UAT processes
    & "$PSScriptRoot\stop_uat.ps1" | Out-Null

    $env:APP_ENV = "UAT"
    $env:DB_URL = "jdbc:h2:tcp://127.0.0.1:9092/~/chronos_realm_uat;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH"
    $env:DB_USER = "sa"
    $env:DB_PASSWORD = ""

    function Start-Microservice($name, $jarPath, $port) {
        if (-not (Test-Path $jarPath)) { throw "Missing JAR for $name at $jarPath. Run build.ps1 first!" }
        $env:SERVER_PORT = "$port"
        $proc = Start-Process -FilePath "java" -ArgumentList "-Xmx224m", "-jar", "`"$jarPath`"" `
            -WorkingDirectory "$RootDir\game-server" `
            -RedirectStandardOutput "$RuntimeDir\$name.log" `
            -RedirectStandardError "$RuntimeDir\$name.err.log" `
            -PassThru -WindowStyle Hidden
        Write-Host "  Started $name (PID=$($proc.Id)) on http://127.0.0.1:$port" -ForegroundColor Cyan
        return $proc.Id
    }

    # 1. Start API Gateway FIRST (hosts local shared H2 PostgreSQL-mode TCP DB on :9092 & initializes 14 tables)
    $gwPid = Start-Microservice "api-gateway" "$RootDir\game-server\api-gateway\target\api-gateway-all.jar" 8081
    Write-Host "  Waiting 3s for Shared SQL TCP Server (:9092) & 14-table ERD schema init..." -ForegroundColor DarkGray
    Start-Sleep -Seconds 3

    # 2. Start 4 Domain Microservices
    $authPid     = Start-Microservice "auth-service" "$RootDir\game-server\auth-service\target\auth-service-all.jar" 8082
    $charPid     = Start-Microservice "character-item-service" "$RootDir\game-server\character-item-service\target\character-item-service-all.jar" 8083
    $worldPid    = Start-Microservice "world-admin-service" "$RootDir\game-server\world-admin-service\target\world-admin-service-all.jar" 8084
    $realtimePid = Start-Microservice "realtime-game-service" "$RootDir\game-server\realtime-game-service\target\realtime-game-service-all.jar" 8085

    # 3. Start Nuxt.js Portal (:3001)
    $nuxtEntry = "$RootDir\web-portal\.output\server\index.mjs"
    if (-not (Test-Path $nuxtEntry)) { throw "Missing Nuxt build at $nuxtEntry. Run build.ps1 first!" }
    $env:PORT = "3001"
    $env:HOST = "0.0.0.0"
    $env:NUXT_PUBLIC_API_BASE = "http://localhost:8081"
    $env:NUXT_PUBLIC_WS_BASE = "ws://localhost:8081"
    $portalProc = Start-Process -FilePath "node" -ArgumentList "`"$nuxtEntry`"" `
        -WorkingDirectory "$RootDir\web-portal" `
        -RedirectStandardOutput "$RuntimeDir\web-portal.log" `
        -RedirectStandardError "$RuntimeDir\web-portal.err.log" `
        -PassThru -WindowStyle Hidden
    Write-Host "  Started web-portal (PID=$($portalProc.Id)) on http://127.0.0.1:3001" -ForegroundColor Cyan

    @{
        pids       = @($gwPid, $authPid, $charPid, $worldPid, $realtimePid, $portalProc.Id)
        deployedAt = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    } | ConvertTo-Json | Set-Content "$RuntimeDir\uat_pids.json"
}

# Health Checks (verify ALL 5 backend microservices via API Gateway + Nuxt Portal)
Write-Host "`n[Healthcheck] Verifying API Gateway + 4 Microservices + Nuxt Portal..." -ForegroundColor Yellow
$gatewayOk = $false
$portalOk = $false

for ($i = 1; $i -le 30; $i++) {
    if (-not $gatewayOk) {
        try {
            $res = Invoke-RestMethod -Uri "http://127.0.0.1:8081/health" -TimeoutSec 2
            if ($res.status -eq "UP") {
                $gatewayOk = $true
                Write-Host "  OK: API Gateway UP (dbMode=$($res.dbMode)) | auth=$($res.microservices.'auth-service') | char=$($res.microservices.'character-item-service') | world=$($res.microservices.'world-admin-service') | realtime=$($res.microservices.'realtime-game-service')" -ForegroundColor Green
            }
        } catch {}
    }
    if (-not $portalOk) {
        try {
            $resp = Invoke-WebRequest -Uri "http://127.0.0.1:3001" -UseBasicParsing -TimeoutSec 2
            if ($resp.StatusCode -eq 200) {
                $portalOk = $true
                Write-Host "  OK: Nuxt.js UAT Portal HTTP 200" -ForegroundColor Green
            }
        } catch {}
    }
    if ($gatewayOk -and $portalOk) { break }
    Start-Sleep -Seconds 1
}

if (-not $gatewayOk) { throw "Microservices healthcheck failed! Check logs in $RuntimeDir" }
if (-not $portalOk)  { throw "Nuxt Portal healthcheck failed! Check $RuntimeDir\web-portal.err.log" }

Write-Host "`n=====================================================" -ForegroundColor Green
Write-Host "  [MICROSERVICES UAT READY FOR REVIEW]" -ForegroundColor Green
Write-Host "  - Web Portal (Nuxt.js)   : http://localhost:3001" -ForegroundColor White
Write-Host "  - Play Game (Embedded)   : http://localhost:3001/play" -ForegroundColor White
Write-Host "  - API Gateway Health     : http://localhost:8081/health" -ForegroundColor White
Write-Host "  - Auth Microservice      : http://localhost:8082/health" -ForegroundColor DarkGray
Write-Host "  - Character/Item Service : http://localhost:8083/health" -ForegroundColor DarkGray
Write-Host "  - World/Admin Service    : http://localhost:8084/health" -ForegroundColor DarkGray
Write-Host "  - Realtime WS Service    : http://localhost:8085/health" -ForegroundColor DarkGray
Write-Host "=====================================================" -ForegroundColor Green
exit 0
