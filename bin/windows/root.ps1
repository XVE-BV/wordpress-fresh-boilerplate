# Runs a command in the PHP container as root. Ex: bin/root apt-get update
. "$PSScriptRoot\common.ps1"
if ($args.Count -eq 0) { Write-Host 'Usage: bin/root <command> [args]'; exit 1 }
Invoke-Compose (@('exec') + (Get-TtyArgs) + @('-u', 'root', 'phpfpm') + $args)
