@echo off
setlocal
set "SALT_ENGINE=%WF_GODOT%"
if not defined SALT_ENGINE set "SALT_ENGINE=%~dp0..\..\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64.exe"
if exist "%SALT_ENGINE%" goto run
where godot >nul 2>nul
if errorlevel 1 (
  echo Godot 4.6.3 was not found. Set WF_GODOT to the Godot executable.
  pause
  exit /b 1
)
set "SALT_ENGINE=godot"
:run
if not exist "%~dp0game\.godot\uid_cache.bin" (
  echo Importing game resources...
  "%SALT_ENGINE%" --headless --path "%~dp0game" --import
  if errorlevel 1 (
    echo Godot import failed.
    pause
    exit /b 1
  )
)
start "Saltwind Beacon" "%SALT_ENGINE%" --path "%~dp0game"
