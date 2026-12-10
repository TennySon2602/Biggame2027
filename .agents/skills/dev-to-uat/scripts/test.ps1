# ==============================================================================
# STAGE 3: TEST SCRIPT (Mandatory Quality Gate before UAT Deploy)
# ==============================================================================
$ErrorActionPreference = "Stop"
$env:PATH = "$env:USERPROFILE\scoop\shims;$env:USERPROFILE\scoop\apps\nodejs-lts\current;$env:USERPROFILE\scoop\apps\nodejs-lts\current\bin;$env:PATH"
$RootDir = (Resolve-Path "$PSScriptRoot\..\..\..\..").Path

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  [TEST] CHRONOS REALM 2D - AUTOMATED TEST SUITE" -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan

# 1. Kotlin Backend Unit & Business Rule Tests
Write-Host "`n[1/3] Running Kotlin Backend Tests (5 Classes, Over-level Debuff, Class-Lock, Boss Loot)..." -ForegroundColor Yellow
Push-Location "$RootDir\game-server"
try {
    & mvn -B test
    if ($LASTEXITCODE -ne 0) { throw "Kotlin Backend tests FAILED!" }
    Write-Host "  OK: Kotlin Backend tests passed 100%." -ForegroundColor Green
} finally {
    Pop-Location
}

# 2. Nuxt.js Frontend Logic & Composable Tests
Write-Host "`n[2/3] Running Nuxt.js Portal Logic Tests (Vitest)..." -ForegroundColor Yellow
Push-Location "$RootDir\web-portal"
try {
    & npm run test
    if ($LASTEXITCODE -ne 0) { throw "Nuxt.js Portal tests FAILED!" }
    Write-Host "  OK: Nuxt.js Portal tests passed 100%." -ForegroundColor Green
} finally {
    Pop-Location
}

# 3. Validate Godot Project & Embedded Game Client Integrity
Write-Host "`n[3/3] Validating Godot 4 Project & Embedded Web Client Bundle..." -ForegroundColor Yellow
$requiredFiles = @(
    "$RootDir\game-client\project.godot",
    "$RootDir\game-client\export_presets.cfg",
    "$RootDir\game-client\scripts\GameClient.gd",
    "$RootDir\web-portal\public\game\index.html"
)
foreach ($f in $requiredFiles) {
    if (-not (Test-Path $f)) { throw "Missing required game client file: $f" }
}
Write-Host "  OK: All Godot project & Web Game Client files verified." -ForegroundColor Green

Write-Host "`n=====================================================" -ForegroundColor Green
Write-Host "  [TEST PASSED] 100% Quality Gate Passed!" -ForegroundColor Green
Write-Host "=====================================================" -ForegroundColor Green
exit 0
