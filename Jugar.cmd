@echo off
set "MOMOI_GODOT=%LOCALAPPDATA%\CodexTools\Godot\Godot_v4.7.2-stable_win64.exe"
if exist "%MOMOI_GODOT%" (
  start "" "%MOMOI_GODOT%" --path "%~dp0."
) else (
  echo No encontramos Godot portable en esta PC.
  echo Abre project.godot con Godot 4.7.2 o una version compatible.
  echo Descarga oficial: https://godotengine.org/download/windows/
  pause
)
