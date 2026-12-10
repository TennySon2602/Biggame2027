# Stop local UAT processes cleanly
$RootDir = (Resolve-Path "$PSScriptRoot\..\..\..\..").Path
$pidFile = "$RootDir\.uat_runtime\uat_pids.json"
if (Test-Path $pidFile) {
    $pids = Get-Content $pidFile | ConvertFrom-Json
    foreach ($p in @($pids.backendPid, $pids.portalPid)) {
        if ($p) {
            Stop-Process -Id $p -Force -ErrorAction SilentlyContinue
            Write-Host "Stopped UAT process PID=$p"
        }
    }
    Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
}
if (Get-Command docker -ErrorAction SilentlyContinue) {
    Push-Location $RootDir
    try { docker compose -f docker-compose.uat.yml down 2>$null } catch {}
    Pop-Location
}
Write-Host "UAT environment stopped."
