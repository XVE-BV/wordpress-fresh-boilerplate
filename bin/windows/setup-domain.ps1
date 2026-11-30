# Native Windows twin of bin/setup-domain: hosts entries and CA trust, one UAC
# prompt, only when something is missing.
. "$PSScriptRoot\common.ps1"
$ca = Join-Path $Root 'docker\certs\rootCA.pem'
if (-not (Test-Path $ca)) {
    & "$PSScriptRoot\setup-ssl.ps1"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
& (Join-Path $Root 'bin\lib\windows-trust.ps1') -CaFile $ca -HostNames "$Domain,mail.$Domain,db.$Domain"
if ($LASTEXITCODE -ne 0) {
    Write-Host '! Windows hosts/CA update failed. Re-run bin/setup-domain and accept the UAC prompt.'
}
