@echo off
rem Construit Sea-Battle.dsk et Sea-Battle.cdt.
py -3 "%~dp0outils\construit.py"
if errorlevel 1 (pause & exit /b 1)
