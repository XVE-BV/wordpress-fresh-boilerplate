# Builds (cached) and starts all containers, waiting until they are up.
. "$PSScriptRoot\common.ps1"
Invoke-Compose (@('up', '-d', '--build', '--wait', '--remove-orphans') + $args)
