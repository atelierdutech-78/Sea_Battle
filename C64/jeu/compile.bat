@echo off
rem Assemble bataille_navale.asm en bataille_navale.prg.
py -3 "%~dp0outils\assemble.py" "%~dp0bataille_navale.asm" "%~dp0bataille_navale.prg"
if errorlevel 1 (pause & exit /b 1)
