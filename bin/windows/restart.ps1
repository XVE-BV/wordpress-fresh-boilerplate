. "$PSScriptRoot\common.ps1"
Invoke-Compose (@('stop') + $args)
& "$PSScriptRoot\start.ps1" @args
exit $LASTEXITCODE
