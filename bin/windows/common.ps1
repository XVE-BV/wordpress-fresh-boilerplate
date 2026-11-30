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
