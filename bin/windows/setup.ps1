# Native Windows twin of bin/setup; keep the steps in sync. Usage: bin/setup [domain]
. "$PSScriptRoot\common.ps1"

if (-not (Test-Docker)) {
    Write-Host 'Docker is not running. Start Docker Desktop and re-run bin/setup.'
    exit 1
}

if (-not (Test-Path .env)) { Copy-Item .env.example .env }
if ($args.Count -gt 0) { Set-EnvValue 'DOMAIN' $args[0] }
# Docker Desktop ignores ownership on Windows mounts; 1000 is as good as any.
Set-EnvValue 'HOST_UID' '1000'
Set-EnvValue 'HOST_GID' '1000'
. "$PSScriptRoot\common.ps1"

Write-Host "==> Certificate for $Domain"
& "$PSScriptRoot\setup-ssl.ps1"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host '==> Hosts file and CA trust'
& "$PSScriptRoot\setup-domain.ps1"

Write-Host '==> Containers'
& "$PSScriptRoot\start.ps1"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host '==> WordPress'
Invoke-Compose @('exec', '-T', '-u', 'www-data', 'phpfpm', 'bash', 'bin/lib/install-wordpress.sh')
Start-Process (Join-Path $Root 'setup-complete.html')
