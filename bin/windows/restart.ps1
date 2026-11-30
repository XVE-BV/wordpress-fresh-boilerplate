. "$PSScriptRoot\common.ps1"
Invoke-Compose (@('stop') + $args)
Invoke-Compose (@('up', '-d', '--build', '--wait', '--remove-orphans') + $args)
