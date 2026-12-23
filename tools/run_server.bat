@echo off
setlocal
set "PROJECT_ROOT=%~dp0.."
if defined GODOT_COMMAND (
  set "GODOT_EXE=%GODOT_COMMAND%"
) else (
  set "GODOT_EXE=%PROJECT_ROOT%\tools\godot\Godot_v4.8-stable_win64.exe"
)
"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" res://scenes/networking/network_session.tscn -- --server %*
exit /b %errorlevel%
