@echo off
rem Ouvre le jeu dans VICE.
py -3 "%~dp0outils\vice.py" "%~dp0bataille_navale.prg"
if errorlevel 1 (pause & exit /b 1)
