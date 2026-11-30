# WP-CLI in the PHP container. Ex: bin/wp plugin list
. "$PSScriptRoot\common.ps1"
Invoke-Compose (@('exec') + (Get-TtyArgs) + @('-u', 'www-data', 'phpfpm', 'wp') + $args)
