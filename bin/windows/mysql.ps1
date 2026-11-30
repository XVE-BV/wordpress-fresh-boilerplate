# MariaDB client on the WordPress database. To load a dump, use bin/db-import.
. "$PSScriptRoot\common.ps1"
$db = Read-EnvFile 'env\db.env'
Invoke-Compose (@('exec') + (Get-TtyArgs) + @('db', 'mariadb', "-u$($db['MYSQL_USER'])", "-p$($db['MYSQL_PASSWORD'])", $db['MYSQL_DATABASE']) + $args)
