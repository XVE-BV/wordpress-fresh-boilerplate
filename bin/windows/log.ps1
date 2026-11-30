# bin/log wp: WordPress's debug.log. bin/log [service...]: container logs.
. "$PSScriptRoot\common.ps1"
if ($args.Count -gt 0 -and $args[0] -eq 'wp') {
    $log = Join-Path $Root 'public\wp-content\debug.log'
    if (-not (Test-Path $log)) { New-Item -ItemType File $log | Out-Null }
    Get-Content $log -Tail 100 -Wait
    exit 0
}
Invoke-Compose (@('logs', '-f', '--tail=100') + $args)
