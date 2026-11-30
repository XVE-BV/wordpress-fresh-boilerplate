# Native Windows twin of bin/db-import: replaces the local database with a dump
# (.sql or .sql.gz) and points it at this site. Ex: bin/db-import C:\Users\you\Downloads\backup.sql.gz
if ($args.Count -ne 1 -or -not (Test-Path -LiteralPath $args[0] -PathType Leaf)) {
    Write-Host 'Usage: bin/db-import <dump.sql|dump.sql.gz>'
    exit 1
}
# Resolve before common.ps1 moves to the repo root.
$dump = (Resolve-Path -LiteralPath $args[0]).Path
. "$PSScriptRoot\common.ps1"

$target = if ($dump -like '*.gz') { '/tmp/db-import.sql.gz' } else { '/tmp/db-import.sql' }
Invoke-Compose @('cp', $dump, "phpfpm:$target")
& docker @(ConvertTo-NativeArgs @('compose', 'exec', '-T', '-u', 'www-data', 'phpfpm', 'bash', 'bin/lib/db-import.sh', $target))
$status = $LASTEXITCODE
& docker compose exec -T phpfpm rm -f $target
exit $status
