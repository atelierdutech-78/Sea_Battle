@echo off
rem Ouvre le jeu dans VICE avec un modem simule. Gardez la fenetre ouverte.
py -3 "%~dp0reseau\pont_modem.py" --jeu "%~dp0bataille_navale.prg"
if errorlevel 1 (pause & exit /b 1)
