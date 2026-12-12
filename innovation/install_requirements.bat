@echo off
REM NGOGA Honore 29693 wed TrafficFineTrack - Phase VII: install the Python packages once
cd /d "%~dp0"
py --version
py -m pip install -r requirements.txt
echo.
echo Done. Now double-click run_app.bat
pause
