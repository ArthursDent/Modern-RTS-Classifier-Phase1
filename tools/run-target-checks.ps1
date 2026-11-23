param([string]$Godot = 'C:/Users/Andrew/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe')
$ErrorActionPreference = 'Continue'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
foreach ($suite in @('target_range','combat_accuracy','world_combat','commander_decisions','commander_combat_params','world_save')) {
    $logPath = "outputs/test_${suite}_target_range.log"
    & $Godot --headless --path . --script "res://tests/test_$suite.gd" *> $logPath
    $engineExit = $LASTEXITCODE
    Get-Content -LiteralPath $logPath -Tail 3
    if ($engineExit -ne 0 -or (Select-String -LiteralPath $logPath -Pattern 'SCRIPT ERROR:|FAIL:' -Quiet)) {
        throw "Suite $suite failed; see $logPath"
    }
}
