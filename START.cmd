@echo off
setlocal
set "PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\LocalWeb.ps1" -Action Start %*
set "result=%errorlevel%"
if not "%result%"=="0" if not defined SMARTRESIDENCE_NO_PAUSE pause
exit /b %result%
