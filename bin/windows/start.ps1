# Builds (cached) and starts all containers, waiting until they are up.
# Starts Docker Desktop first if needed and checks the ports are free.
. "$PSScriptRoot\common.ps1"
Start-DockerIfNeeded
Assert-PortsFree
Invoke-Compose (@('up', '-d', '--build', '--wait', '--remove-orphans') + $args)
