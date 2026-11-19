@echo off
setlocal
pushd "%~dp0"
echo Starting Haiku 5.5 versus GPT-5.4 mini using paid OpenRouter requests.
echo Each launch has a new $3 total local budget guard, split $1.50 per side.
py tools\commander_helper\launch_duel.py --real --budget 3
if errorlevel 1 pause
popd
