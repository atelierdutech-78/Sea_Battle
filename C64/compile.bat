@echo off
rem Assemble bataille_navale.asm en seabat.prg.
py -3 "%~dp0outils\assemble.py" "%~dp0bataille_navale.asm" "%~dp0seabat.prg"
if errorlevel 1 (pause & exit /b 1)
