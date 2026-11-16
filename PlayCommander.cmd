@echo off
setlocal
pushd "%~dp0"
where godot.exe >nul 2>&1
if not errorlevel 1 (
    start "" godot.exe --path . -- --commander-test
    goto done
)
for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do (
    for %%G in ("%%D\Godot*_win64.exe") do if exist "%%~fG" (
        start "" "%%~fG" --path . -- --commander-test
        goto done
    )
)
echo Godot was not found. Use the Commander test button after opening project.godot.
pause
:done
popd
