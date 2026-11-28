@echo off
setlocal
rem Red commander: balanced, infantry_technical, armor, air or turtle (e.g. PlayFronts.cmd turtle); "none" leaves Red standing.
set RED=%~1
if "%RED%"=="" set RED=balanced
set REDARG=--red=%RED%
if /i "%RED%"=="none" set REDARG=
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
