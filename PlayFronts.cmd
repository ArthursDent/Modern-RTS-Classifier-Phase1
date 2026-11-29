@echo off
setlocal
rem Red: infantry_rush, armor, air, helicopter_flank, turtle, drone_raid (also balanced, infantry_technical); "none" leaves Red standing.
rem An optional second name hands Blue to a scripted commander too (e.g. PlayFronts.cmd armor balanced) to watch them fight.
set RED=%~1
if "%RED%"=="" set RED=balanced
set REDARG=--red=%RED%
if /i "%RED%"=="none" set REDARG=
if not "%~2"=="" set REDARG=%REDARG% --blue=%~2
pushd "%~dp0"
where godot.exe >nul 2>&1
if not errorlevel 1 (
    start "" godot.exe --path . -- --two-site-map-dev --site=blue_north --template=fronts %REDARG%
    goto done
)
for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do (
    for %%G in ("%%D\Godot*_win64.exe") do if exist "%%~fG" (
        start "" "%%~fG" --path . -- --two-site-map-dev --site=blue_north --template=fronts %REDARG%
        goto done
    )
)
echo Godot was not found. Open project.godot in Godot 4.7.2 to play.
pause
:done
popd
