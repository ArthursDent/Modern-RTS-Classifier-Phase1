@echo off
setlocal
pushd "%~dp0"
py tools\commander_helper\launch_duel.py %*
if errorlevel 1 pause
popd
