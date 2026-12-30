@echo off
cd /d "%~dp0"
where py >nul 2>nul
if errorlevel 1 (
  echo Python nao encontrado.
  echo Vou abrir a pagina de download. Na instalacao, marque "Add python.exe to PATH".
  start https://www.python.org/downloads/
  pause
  exit /b
)
start "" pyw "%~dp0rag_gui.py"
