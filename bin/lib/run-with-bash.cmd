@echo off
rem Runs the bash script named in %BASH_SCRIPT% with Git Bash, passing all arguments.
rem Used by the bin\*.cmd shims so PowerShell and cmd users can type bin/setup etc.
set "GITBASH=%ProgramFiles%\Git\bin\bash.exe"
if exist "%GITBASH%" goto run
for /f "delims=" %%G in ('where git.exe 2^>nul') do (
  set "GITBASH=%%~dpG..\bin\bash.exe"
  goto run
)
:run
if not exist "%GITBASH%" (
  echo Git Bash not found. Install Git for Windows from https://git-scm.com/download/win and try again.
  exit /b 1
)
"%GITBASH%" "%BASH_SCRIPT:\=/%" %*
exit /b %errorlevel%
