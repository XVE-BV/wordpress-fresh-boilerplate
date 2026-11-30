# Removes the containers and the database volume. WordPress files in public\ stay.
. "$PSScriptRoot\common.ps1"
$answer = Read-Host 'This deletes the local database. Continue? [y/N]'
if ($answer -ne 'y') { exit 1 }
Invoke-Compose @('down', '-v', '--remove-orphans')
