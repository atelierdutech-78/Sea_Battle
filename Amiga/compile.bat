@echo off
rem Construit SeaBattle et Sea-Battle.adf.
py -3 "%~dp0outils\construit.py"
if errorlevel 1 (pause & exit /b 1)
