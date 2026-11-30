# Shell in the PHP container.
. "$PSScriptRoot\common.ps1"
Invoke-Compose (@('exec') + (Get-TtyArgs) + @('-u', 'www-data', 'phpfpm', 'bash'))
