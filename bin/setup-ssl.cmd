@echo off
rem Windows entry point (PowerShell, cmd): runs the bash script of the same name.
setlocal
set "BASH_SCRIPT=%~dpn0"
call "%~dp0lib\run-with-bash.cmd" %*
exit /b %errorlevel%
