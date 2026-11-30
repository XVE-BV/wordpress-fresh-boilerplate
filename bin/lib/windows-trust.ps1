# Adds hosts entries and trusts the local CA on Windows, with one UAC prompt
# and only when something is missing. Called by bin/setup-domain from Git Bash
# or WSL. Usage: windows-trust.ps1 -CaFile C:\path\rootCA.pem -HostNames a.test,mail.a.test
param(
    [Parameter(Mandatory)][string]$CaFile,
    [Parameter(Mandatory)][string]$HostNames
)
$ErrorActionPreference = 'Stop'
# The elevated copy runs in its own window that closes on exit; keep its error
# in a file so the calling copy can print it.
$errorLog = Join-Path $PSScriptRoot 'last-error.txt'
trap { Write-Host $_; $_ | Out-String | Set-Content $errorLog; exit 1 }

$names = $HostNames -split ','
$hostsFile = "$env:SystemRoot\System32\drivers\etc\hosts"
$cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2 $CaFile

# The .NET store API instead of the Cert: drive, which is missing when this
# runs under Windows PowerShell started from PowerShell 7.
$store = New-Object System.Security.Cryptography.X509Certificates.X509Store 'Root', 'LocalMachine'
$store.Open('ReadOnly')
$needCa = $store.Certificates.Find('FindByThumbprint', $cert.Thumbprint, $false).Count -eq 0
$store.Close()
$lines = @(Get-Content $hostsFile -ErrorAction SilentlyContinue)
$missing = @($names | Where-Object {
    $pattern = '^\s*127\.0\.0\.1\s+(.*\s)?' + [regex]::Escape($_) + '(\s|$)'
    -not ($lines -match $pattern)
})

if (-not $needCa -and $missing.Count -eq 0) {
    Write-Host 'Windows: hosts entries and local CA already in place.'
    exit 0
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host 'Windows: approve the UAC prompt to update the hosts file and trust the local CA...'
    $argList = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -CaFile `"$CaFile`" -HostNames `"$HostNames`""
    Remove-Item $errorLog -ErrorAction SilentlyContinue
    $p = Start-Process powershell -Verb RunAs -Wait -PassThru -ArgumentList $argList
    if ($p.ExitCode -ne 0 -and (Test-Path $errorLog)) { Get-Content $errorLog | Write-Host }
    exit $p.ExitCode
}

if ($needCa) {
    $store.Open('ReadWrite')
    $store.Add($cert)
    $store.Close()
    Write-Host "Trusted local CA: $($cert.Subject)"
}
if ($missing.Count -gt 0) {
    # One write, retried: the DNS client briefly locks the hosts file after a change.
    $text = ($missing | ForEach-Object { "`r`n127.0.0.1 $_" }) -join ''
    for ($try = 1; ; $try++) {
        try { [IO.File]::AppendAllText($hostsFile, $text); break }
        catch { if ($try -ge 10) { throw }; Start-Sleep -Milliseconds 500 }
    }
    $missing | ForEach-Object { Write-Host "hosts: 127.0.0.1 $_" }
}
