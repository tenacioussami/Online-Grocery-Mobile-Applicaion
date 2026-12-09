@echo off
setlocal
cd /d "%~dp0"
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter was not found. Add Flutter's bin folder to PATH.
  pause
  exit /b 1
)
call flutter pub get
if errorlevel 1 (
  echo Dependency setup failed. Read the error above.
  pause
  exit /b 1
)
call flutter run
pause
