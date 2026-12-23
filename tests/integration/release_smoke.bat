@echo off
setlocal
set "PROJECT_ROOT=%~dp0..\.."
if defined GODOT_COMMAND (
  set "GODOT_EXE=%GODOT_COMMAND%"
) else (
  set "GODOT_EXE=%PROJECT_ROOT%\tools\godot\Godot_v4.8-stable_win64.exe"
)
"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --import --quit-after 2 || exit /b 1
"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --script res://tests/integration/movement_check.gd || exit /b 1
"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --script res://tests/integration/prediction_check.gd || exit /b 1
"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --script res://tests/integration/classes_check.gd || exit /b 1
"%GODOT_EXE%" --headless --path "%PROJECT_ROOT%" --script res://tests/integration/objective_check.gd || exit /b 1
echo Frontline Windows release smoke passed.
