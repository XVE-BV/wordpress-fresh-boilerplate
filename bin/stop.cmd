@echo off
rem Windows entry point for PowerShell and cmd: runs bin\windows\<this name>.ps1
rem with Windows PowerShell, whatever the execution policy. PSModulePath is
rem cleared so a PowerShell 7 parent cannot break module loading in 5.1.
setlocal
set "PSModulePath="
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows\%~n0.ps1" %*
exit /b %errorlevel%
