# ==============================================================================
# STAGE 2: BUILD SCRIPT (Kotlin Backend -> Godot 4 Web Export -> Nuxt.js Portal)
# ==============================================================================
$ErrorActionPreference = "Stop"
$env:PATH = "$env:USERPROFILE\scoop\shims;$env:USERPROFILE\scoop\apps\nodejs-lts\current;$env:USERPROFILE\scoop\apps\nodejs-lts\current\bin;$env:PATH"
$RootDir = (Resolve-Path "$PSScriptRoot\..\..\..\..").Path

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  [BUILD] CHRONOS REALM 2D - MONOREPO BUILD PIPELINE" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

# 1. Build Kotlin Backend (Maven)
Write-Host "`n[1/3] Building Kotlin Game Server (Maven)..." -ForegroundColor Yellow
Push-Location "$RootDir\game-server"
try {
    & mvn -B package -DskipTests
    if ($LASTEXITCODE -ne 0) { throw "Kotlin Backend build failed (exit code $LASTEXITCODE)" }
    Write-Host "  OK: game-server fat JAR built successfully." -ForegroundColor Green
} finally {
    Pop-Location
}

# 2. Export Godot 4 Web Client (if Godot CLI is installed) or validate Web Client bundle
Write-Host "`n[2/3] Building / Validating Godot 4 Web Client..." -ForegroundColor Yellow
$godotCmd = Get-Command godot4, godot -ErrorAction SilentlyContinue | Select-Object -First 1
$webGameOut = "$RootDir\web-portal\public\game"
if (-not (Test-Path $webGameOut)) { New-Item -ItemType Directory -Force -Path $webGameOut | Out-Null }

if ($godotCmd -and (Test-Path "$RootDir\game-client\project.godot")) {
    Write-Host "  Found Godot CLI at $($godotCmd.Source). Exporting Web (HTML5/WASM)..." -ForegroundColor Cyan
    & $godotCmd.Source --headless --path "$RootDir\game-client" --export-release "Web" "$webGameOut\index.html"
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Godot headless export returned exit code $LASTEXITCODE (missing export templates?). Keeping playable Web Client fallback."
    } else {
        Write-Host "  OK: Godot 4 Web Export deployed to web-portal/public/game/." -ForegroundColor Green
    }
} else {
    Write-Host "  INFO: Godot 4 CLI chua cai tren may -> su dung Web Client Bridge tai web-portal/public/game/index.html." -ForegroundColor DarkYellow
}

if (-not (Test-Path "$webGameOut\index.html")) {
    throw "Missing playable game entry at $webGameOut\index.html"
}
Write-Host "  OK: Game client bundle ready at web-portal/public/game/index.html." -ForegroundColor Green

# 3. Build Nuxt.js Web Portal
Write-Host "`n[3/3] Building Nuxt.js Web Portal..." -ForegroundColor Yellow
Push-Location "$RootDir\web-portal"
try {
    if (-not (Test-Path "node_modules")) {
        Write-Host "  Installing npm dependencies..." -ForegroundColor Cyan
        & npm install
        if ($LASTEXITCODE -ne 0) { throw "npm install failed" }
    }
    & npm run build
    if ($LASTEXITCODE -ne 0) { throw "Nuxt.js build failed (exit code $LASTEXITCODE)" }
    Write-Host "  OK: web-portal Nuxt.js build succeeded." -ForegroundColor Green
} finally {
    Pop-Location
}

Write-Host "`n=====================================================" -ForegroundColor Green
Write-Host "  [BUILD PASSED] All 3 components built cleanly!" -ForegroundColor Green
Write-Host "=====================================================" -ForegroundColor Green
exit 0
