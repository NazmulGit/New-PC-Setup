@echo off
rem New PC Setup launcher - double-click or run: setup.cmd [-All|-Apps|-Essentials|-Only a,b|-DryRun|-List|-SetPassword]
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1" %*
set RC=%ERRORLEVEL%
echo.
if "%~1"=="" pause
exit /b %RC%
