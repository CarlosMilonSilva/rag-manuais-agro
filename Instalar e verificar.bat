@echo off
rem Abre a janela de instalacao e verificacao (PowerShell), sem alterar a politica de seguranca do Windows.
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0instalar.ps1"
