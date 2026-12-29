@echo off
rem Ouvre le jeu dans FS-UAE.
py -3 "%~dp0outils\fsuae.py"
if errorlevel 1 (pause & exit /b 1)
