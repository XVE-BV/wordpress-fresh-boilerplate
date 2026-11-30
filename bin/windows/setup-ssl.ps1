# Native Windows twin of bin/setup-ssl: certificate for the domain and its
# mail. and db. subdomains.
. "$PSScriptRoot\common.ps1"
Invoke-Docker @('volume', 'create', 'xve-mkcert-ca') | Out-Null
Invoke-Compose @('run', '--rm', '--build', 'mkcert', $Domain, "mail.$Domain", "db.$Domain")
