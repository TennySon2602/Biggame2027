# ==============================================================================
# 1-CLICK LOCAL LAUNCHER: 5 Kotlin Microservices + SQL DB + Nuxt.js Portal
# Giữ toàn bộ dịch vụ chạy sống liên tục (nhấn Ctrl+C để tắt sạch toàn bộ).
# ==============================================================================
$ErrorActionPreference = "Stop"
$env:PATH = "$env:USERPROFILE\scoop\shims;$env:USERPROFILE\scoop\apps\nodejs-lts\current;$env:USERPROFILE\scoop\apps\nodejs-lts\current\bin;$env:PATH"
$RootDir = $PSScriptRoot
$RuntimeDir = "$RootDir\.uat_runtime"
if (-not (Test-Path $RuntimeDir)) { New-Item -ItemType Directory -Force -Path $RuntimeDir | Out-Null }

$env:APP_ENV = "UAT"

$envFile = "$RootDir\.env"
if (Test-Path $envFile) {
    Write-Host "  [ENV] Phat hien file .env -> Nap cau hinh ket noi Supabase / PostgreSQL..." -ForegroundColor Green
    Get-Content $envFile | ForEach-Object {
        $line = $_.Trim()
        if ($line -and -not $line.StartsWith("#") -and $line.Contains("=")) {
            $kv = $line -split "=", 2
            [System.Environment]::SetEnvironmentVariable($kv[0].Trim(), $kv[1].Trim(), "Process")
        }
    }
}

if (-not $env:DB_URL) {
    $env:DB_URL = "jdbc:h2:tcp://127.0.0.1:9092/~/chronos_realm_uat;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH"
    $env:DB_USER = "sa"
    $env:DB_PASSWORD = ""
}

$procs = @()

function Start-Svc($name, $filePath, $argList, $workDir, $portEnv) {
    if ($portEnv) { $env:SERVER_PORT = "$portEnv" }
    $p = Start-Process -FilePath $filePath -ArgumentList $argList -WorkingDirectory $workDir `
        -RedirectStandardOutput "$RuntimeDir\$name.log" `
        -RedirectStandardError "$RuntimeDir\$name.err.log" `
        -PassThru -WindowStyle Hidden
    Write-Host "  [STARTED] $name (PID=$($p.Id))" -ForegroundColor Cyan
    return $p
}

try {
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "  CHRONOS REALM 2D — STARTING 5 MICROSERVICES + NUXT PORTAL" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan

    # 1. API Gateway + Shared H2 (PostgreSQL Mode) SQL Server (:9092)
    $procs += Start-Svc "api-gateway" "java" @("-Xmx224m", "-jar", "$RootDir\game-server\api-gateway\target\api-gateway-all.jar") "$RootDir\game-server" 8081
    Start-Sleep -Seconds 3

    # 2. 4 Domain Microservices
    $procs += Start-Svc "auth-service" "java" @("-Xmx224m", "-jar", "$RootDir\game-server\auth-service\target\auth-service-all.jar") "$RootDir\game-server" 8082
    $procs += Start-Svc "character-item-service" "java" @("-Xmx224m", "-jar", "$RootDir\game-server\character-item-service\target\character-item-service-all.jar") "$RootDir\game-server" 8083
    $procs += Start-Svc "world-admin-service" "java" @("-Xmx224m", "-jar", "$RootDir\game-server\world-admin-service\target\world-admin-service-all.jar") "$RootDir\game-server" 8084
    $procs += Start-Svc "realtime-game-service" "java" @("-Xmx224m", "-jar", "$RootDir\game-server\realtime-game-service\target\realtime-game-service-all.jar") "$RootDir\game-server" 8085

    # 3. Nuxt.js Web Portal (:3001)
    $env:PORT = "3001"
    $env:HOST = "0.0.0.0"
    $env:NUXT_PUBLIC_API_BASE = "http://localhost:8081"
    $env:NUXT_PUBLIC_WS_BASE = "ws://localhost:8081"
    $procs += Start-Svc "web-portal" "node" @("$RootDir\web-portal\.output\server\index.mjs") "$RootDir\web-portal" $null

    @{ pids = ($procs | ForEach-Object { $_.Id }) } | ConvertTo-Json | Set-Content "$RuntimeDir\uat_pids.json"

    Write-Host "`nWaiting for all services to pass healthcheck..." -ForegroundColor Yellow
    for ($i = 1; $i -le 30; $i++) {
        try {
            $gw = Invoke-RestMethod "http://127.0.0.1:8081/health" -TimeoutSec 2
            $web = Invoke-WebRequest "http://127.0.0.1:3001" -UseBasicParsing -TimeoutSec 2
            if ($gw.status -eq "UP" -and $web.StatusCode -eq 200) {
                Write-Host "`n============================================================" -ForegroundColor Green
                Write-Host "  ALL SERVICES UP! (DB=$($gw.dbMode))" -ForegroundColor Green
                Write-Host "  Web Portal (Nuxt.js) : http://localhost:3001" -ForegroundColor White
                Write-Host "  Play Game (Embedded) : http://localhost:3001/play" -ForegroundColor White
                Write-Host "  API Gateway Health   : http://localhost:8081/health" -ForegroundColor White
                Write-Host "============================================================" -ForegroundColor Green
                Write-Host "Running... Press Ctrl+C to stop all services." -ForegroundColor DarkGray
                break
            }
        } catch {}
        Start-Sleep -Seconds 1
    }

    # Keep alive in foreground so child processes remain running
    while ($true) { Start-Sleep -Seconds 5 }
} finally {
    Write-Host "`nStopping all Chronos Realm 2D services..." -ForegroundColor Yellow
    foreach ($p in $procs) {
        if ($p -and -not $p.HasExited) {
            Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
        }
    }
}
