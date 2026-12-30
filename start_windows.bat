@echo off
setlocal
cd /d "%~dp0"
if not exist backend\.venv\Scripts\python.exe (
  echo Creating Python environment...
  py -3.11 -m venv backend\.venv
)
call backend\.venv\Scripts\activate.bat
python -m pip install --upgrade pip
pip install -r backend\requirements.txt
if not exist .env copy .env.example .env
start "SVR SmartFill API" cmd /k "cd /d %~dp0backend && call .venv\Scripts\activate.bat && uvicorn app.main:app --host 127.0.0.1 --port 8000"
start "SVR SmartFill Web" cmd /k "cd /d %~dp0web && py -m http.server 5173"
timeout /t 3 >nul
start http://127.0.0.1:5173
endlocal
