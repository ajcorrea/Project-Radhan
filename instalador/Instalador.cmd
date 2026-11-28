@echo off
rem Instalador do VIctory-NVIDIA - AJCorrea (github.com/ajcorrea/Victory-NVIDIA)
powershell -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0instalar-victory.ps1" %*
if errorlevel 1 pause
