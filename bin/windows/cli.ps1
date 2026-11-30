# Runs a command in the PHP container as the web user. Ex: bin/cli ls public
. "$PSScriptRoot\common.ps1"
if ($args.Count -eq 0) { Write-Host 'Usage: bin/cli <command> [args]'; exit 1 }
Invoke-Compose (@('exec') + (Get-TtyArgs) + @('-u', 'www-data', 'phpfpm') + $args)
