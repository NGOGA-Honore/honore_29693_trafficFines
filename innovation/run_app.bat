@echo off
REM NGOGA Honore 29693 wed TrafficFineTrack - Phase VII: start the Streamlit app
REM Then open http://localhost:8501 in the browser.
cd /d "%~dp0"
py -m streamlit run app.py --server.headless true --server.port 8501
pause
