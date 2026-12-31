@echo off
rem Ouvre le jeu dans konCePCja. "lance.bat 464" ouvre la cassette sur un CPC 464.
py -3 "%~dp0outils\emulateur.py" %*
if errorlevel 1 (pause & exit /b 1)
