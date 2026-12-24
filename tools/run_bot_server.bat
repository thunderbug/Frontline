@echo off
setlocal
echo Starting Frontline with bots. Run tools\run_client.bat to join.
call "%~dp0run_server.bat" --bots=11 %*
set "RESULT=%errorlevel%"
if not "%RESULT%"=="0" pause
exit /b %RESULT%
