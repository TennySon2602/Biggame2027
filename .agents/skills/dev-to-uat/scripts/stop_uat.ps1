# Stop all local UAT microservice processes cleanly
$RootDir = (Resolve-Path "$PSScriptRoot\..\..\..\..").Path
$pidFile = "$RootDir\.uat_runtime\uat_pids.json"
if (Test-Path $pidFile) {
    try {
        $data = Get-Content $pidFile | ConvertFrom-Json
        $allPids = @()
        if ($data.pids) { $allPids += $data.pids }
        if ($data.backendPid) { $allPids += $data.backendPid }
        if ($data.portalPid) { $allPids += $data.portalPid }
        foreach ($p in $allPids) {
            if ($p) {
                Stop-Process -Id $p -Force -ErrorAction SilentlyContinue
                Write-Host "Stopped UAT process PID=$p"
            }
        }
    } catch {}
    Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
}
if (Get-Command docker -ErrorAction SilentlyContinue) {
    Push-Location $RootDir
    try { docker compose -f docker-compose.uat.yml down 2>$null } catch {}
    Pop-Location
}
Write-Host "UAT environment stopped."
