"""Launch the locally hosted SmartFill dashboard in the default browser."""
import subprocess, sys, time, webbrowser
from pathlib import Path
root=Path(__file__).resolve().parents[1]
api=root/'backend'
cmd=[sys.executable,'-m','uvicorn','app.main:app','--host','127.0.0.1','--port','8000']
p=subprocess.Popen(cmd,cwd=api)
time.sleep(2)
webbrowser.open('http://127.0.0.1:5173')
print('SmartFill API running. Serve web/ on port 5173 separately: python -m http.server 5173 -d web')
try:p.wait()
except KeyboardInterrupt:p.terminate()
