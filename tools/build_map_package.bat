@echo off
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build_map_package.ps1" %*
exit /b %errorlevel%
