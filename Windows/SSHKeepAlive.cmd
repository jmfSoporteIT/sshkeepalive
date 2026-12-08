@echo off
rem Abre SSH KeepAlive sin dejar una consola abierta de fondo
start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0SSHKeepAlive.ps1"
