@echo off
rem Ouvre le jeu dans konCePCja avec un modem simule. Gardez la fenetre ouverte.
py -3 "%~dp0outils\reseau.py" %*
if errorlevel 1 (pause & exit /b 1)
