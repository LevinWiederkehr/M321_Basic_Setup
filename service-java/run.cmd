@echo off
rem Startet den Hello-World-REST-Service. Optional: run.cmd <Port>
setlocal
set "PORT=%~1"
if "%PORT%"=="" set "PORT=8080"

where java >nul 2>&1
if errorlevel 1 (
  echo FEHLER: "java" wurde nicht gefunden. Bitte JDK 21 oder neuer installieren.
  exit /b 1
)

echo Starte Service auf Port %PORT% ... (Beenden mit Ctrl+C)
java "%~dp0HelloServer.java" %PORT%
