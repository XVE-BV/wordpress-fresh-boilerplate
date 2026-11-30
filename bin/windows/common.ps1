# Dot-sourced by every bin\windows\*.ps1, the native Windows versions of the
# bash scripts in bin\. Written for Windows PowerShell 5.1, which the bin\*.cmd
# shims always use: stop on errors, repo root as location, .env loaded, and
# helpers that call docker safely.
$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $Root
# .NET file APIs resolve relative paths against this, not Set-Location.
[Environment]::CurrentDirectory = $Root

function Read-EnvFile([string]$Path) {
    $values = @{}
    $full = Join-Path $Root $Path
    if (Test-Path $full) {
        foreach ($line in [IO.File]::ReadAllLines($full)) {
            if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)=(.*)$') {
                $values[$Matches[1]] = $Matches[2].Trim().Trim('"')
            }
        }
    }
    $values
}

# Writes KEY=VALUE into .env with LF endings and no BOM, so bash and compose read it too.
function Set-EnvValue([string]$Key, [string]$Value) {
    $path = Join-Path $Root '.env'
    $lines = New-Object 'Collections.Generic.List[string]'
    $lines.AddRange([string[]][IO.File]::ReadAllLines($path))
    $index = $lines.FindIndex({ param($l) $l.StartsWith("$Key=") })
    if ($index -ge 0) { $lines[$index] = "$Key=$Value" } else { $lines.Add("$Key=$Value") }
    [IO.File]::WriteAllText($path, (($lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding $false))
}

$DotEnv = Read-EnvFile '.env'
$Domain = if ($DotEnv['DOMAIN']) { $DotEnv['DOMAIN'] } else { 'wordpress-site.test' }
$HttpsPort = if ($DotEnv['HTTPS_PORT']) { $DotEnv['HTTPS_PORT'] } else { '443' }
$HttpPort = if ($DotEnv['HTTP_PORT']) { $DotEnv['HTTP_PORT'] } else { '80' }
$DbPort = if ($DotEnv['DB_PORT']) { $DotEnv['DB_PORT'] } else { '3309' }
$SiteUrl = if ($HttpsPort -eq '443') { "https://$Domain" } else { "https://${Domain}:$HttpsPort" }

# Windows PowerShell drops empty arguments and mangles embedded quotes when it
# calls a program. Quote them the way the program's argv parser expects.
function ConvertTo-NativeArgs([string[]]$Arguments) {
    foreach ($a in $Arguments) {
        if ($a -eq '') { '""' }
        elseif ($a -match '[\s"]') { '"' + (($a -replace '(\\*)"', '$1$1\"') -replace '(\\+)$', '$1$1') + '"' }
        else { $a }
    }
}

# Runs docker with the given arguments and exits the script if it fails.
function Invoke-Docker([string[]]$Arguments) {
    & docker @(ConvertTo-NativeArgs $Arguments)
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

function Invoke-Compose([string[]]$Arguments) {
    Invoke-Docker (@('compose') + $Arguments)
}

# -T when input or output is redirected (pipes), like the bash scripts do.
function Get-TtyArgs {
    if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) { @('-T') } else { @() }
}

function Test-Docker {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { return $false }
    # docker writes to stderr when the engine is down; don't let that throw.
    $ErrorActionPreference = 'Continue'
    & docker info *> $null
    $LASTEXITCODE -eq 0
}

# Starts Docker Desktop when the engine isn't running and waits for it.
function Start-DockerIfNeeded {
    if (Test-Docker) { return }
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-Host 'Docker is not installed. Get Docker Desktop: https://www.docker.com/products/docker-desktop/'
        exit 1
    }
    $exe = Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe'
    if (-not (Test-Path $exe)) {
        Write-Host 'Docker is not running. Start Docker Desktop and try again.'
        exit 1
    }
    Write-Host 'Starting Docker Desktop...'
    Start-Process $exe
    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Seconds 3
        if (Test-Docker) { return }
    }
    Write-Host 'Docker Desktop did not come up within 3 minutes. Start it by hand and try again.'
    exit 1
}

# Stops with a readable message when a port this stack publishes is taken by
# something else: another project's container, IIS, XAMPP, a local MySQL...
function Assert-PortsFree {
    $ours = @(& docker compose ps -q)
    $busy = $false
    foreach ($port in @($HttpPort, $HttpsPort, $DbPort)) {
        $container = & docker ps --no-trunc --filter "publish=$port" --format '{{.ID}} {{.Names}}' | Select-Object -First 1
        if ($container) {
            $id, $name = $container -split ' ', 2
            if ($ours -notcontains $id) {
                Write-Host "Port $port is taken by Docker container $name. Stop it with: docker stop $name"
                $busy = $true
            }
            continue
        }
        # Right after a stop, Docker Desktop holds the port a few more seconds.
        for ($try = 0; $try -le 10; $try++) {
            $conn = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue | Select-Object -First 1
            if (-not $conn) { break }
            if ($try -lt 10) { Start-Sleep -Seconds 1 }
        }
        if ($conn) {
            $owner = if ($conn.OwningProcess -eq 4) { 'Windows itself (IIS or another http.sys service)' }
                     else { "$((Get-Process -Id $conn.OwningProcess).ProcessName) (process $($conn.OwningProcess))" }
            Write-Host "Port $port is taken by $owner. Stop it, or pick another port in .env."
            $busy = $true
        }
    }
    if ($busy) { exit 1 }
}
