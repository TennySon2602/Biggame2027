# ==============================================================================
# 1-CLICK BACKEND ONLY LAUNCHER (5 Kotlin Microservices + Shared SQL DB)
# Nhấn Ctrl+C để tắt sạch toàn bộ Backend.
# ==============================================================================
$ErrorActionPreference = "Stop"
$env:PATH = "$env:USERPROFILE\scoop\shims;$env:PATH"
$RootDir = $PSScriptRoot
$RuntimeDir = "$RootDir\.uat_runtime"
if (-not (Test-Path $RuntimeDir)) { New-Item -ItemType Directory -Force -Path $RuntimeDir | Out-Null }

# Nếu chưa build JAR thì tự động build luôn
if (-not (Test-Path "$RootDir\game-server\api-gateway\target\api-gateway-all.jar")) {
    Write-Host "Chua thay file JAR -> Dang tu dong build Maven..." -ForegroundColor Yellow
    Push-Location "$RootDir\game-server"
    & mvn -B package -DskipTests
    Pop-Location
}

$env:APP_ENV = "UAT"

# Tự động nạp file .env (Supabase) nếu người dùng đã cấu hình, ngược lại dùng Local SQL TCP (:9092)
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

function Start-Svc($name, $jarPath, $port) {
    $env:SERVER_PORT = "$port"
    $p = Start-Process -FilePath "java" -ArgumentList "-Xmx224m", "-jar", "`"$jarPath`"" `
        -WorkingDirectory "$RootDir\game-server" `
        -RedirectStandardOutput "$RuntimeDir\$name.log" `
        -RedirectStandardError "$RuntimeDir\$name.err.log" `
        -PassThru -WindowStyle Hidden
    Write-Host "  [STARTED] $name (PID=$($p.Id)) -> http://localhost:$port" -ForegroundColor Cyan
    return $p
}

try {
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "  CHRONOS REALM 2D — BACKEND MICROSERVICES (5 SERVICES)" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan

    # 1. API Gateway + Shared SQL Server (:9092)
    $procs += Start-Svc "api-gateway" "$RootDir\game-server\api-gateway\target\api-gateway-all.jar" 8081
    Start-Sleep -Seconds 3

    # 2. 4 Microservices
    $procs += Start-Svc "auth-service" "$RootDir\game-server\auth-service\target\auth-service-all.jar" 8082
    $procs += Start-Svc "character-item-service" "$RootDir\game-server\character-item-service\target\character-item-service-all.jar" 8083
    $procs += Start-Svc "world-admin-service" "$RootDir\game-server\world-admin-service\target\world-admin-service-all.jar" 8084
    $procs += Start-Svc "realtime-game-service" "$RootDir\game-server\realtime-game-service\target\realtime-game-service-all.jar" 8085

    Write-Host "`nDang kiem tra Healthcheck..." -ForegroundColor Yellow
    for ($i = 1; $i -le 25; $i++) {
        try {
            $gw = Invoke-RestMethod "http://127.0.0.1:8081/health" -TimeoutSec 2
            if ($gw.status -eq "UP") {
                Write-Host "`n============================================================" -ForegroundColor Green
                Write-Host "  BACKEND READY! (DB=$($gw.dbMode))" -ForegroundColor Green
                Write-Host "  - API Gateway : http://localhost:8081  (Health: /health)" -ForegroundColor White
                Write-Host "  - WebSocket   : ws://localhost:8081/ws/game" -ForegroundColor White
                Write-Host "============================================================" -ForegroundColor Green
                Write-Host "Dang chay... Nhan Ctrl+C de tat toan bo Backend." -ForegroundColor DarkGray
                break
            }
        } catch {}
        Start-Sleep -Seconds 1
    }

    while ($true) { Start-Sleep -Seconds 5 }
} finally {
    Write-Host "`nDang tat 5 Microservices..." -ForegroundColor Yellow
    foreach ($p in $procs) {
        if ($p -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
    }
}
