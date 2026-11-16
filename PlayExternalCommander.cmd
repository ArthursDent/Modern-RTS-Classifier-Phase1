@echo off
setlocal
pushd "%~dp0"
echo Start tools/commander_helper/helper.py separately with your configured provider.
echo This launcher selects the EXTERNAL commander. It never substitutes a script.
where godot.exe >nul 2>&1
if not errorlevel 1 (
    start "" godot.exe --path . -- --commander-test --external-commander
    goto done
)
for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do (
    for %%G in ("%%D\Godot*_win64.exe") do if exist "%%~fG" (
        start "" "%%~fG" --path . -- --commander-test --external-commander
        goto done
    )
)
echo Godot was not found.
pause
:done
popd
