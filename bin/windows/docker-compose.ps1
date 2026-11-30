# docker compose from the repo root. compose.override.yaml is picked up when present.
. "$PSScriptRoot\common.ps1"
Invoke-Compose $args
