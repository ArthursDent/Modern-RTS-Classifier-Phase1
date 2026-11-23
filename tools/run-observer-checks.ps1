param(
    [string]$Godot = 'C:/Users/Andrew/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe',
    [ValidatePattern('^[a-z0-9_]+$')][string[]]$Suites = @('observer_shortlist','sight_lookup','visibility_range','hills','drones','anti_air','world_combat','world_save','commander_decisions'),
    [ValidatePattern('^[a-z0-9_]+$')][string]$Tag = 'observer_shortlist',
    [ValidatePattern('^[a-z0-9_]*$')][string]$ExtraSuite = ''
)
$ErrorActionPreference = 'Continue'
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
if ($ExtraSuite) { $Suites = @($ExtraSuite) + $Suites }
foreach ($suite in $Suites) {
    $logPath = "outputs/test_${suite}_${Tag}.log"
    & $Godot --headless --path . --quit-after 600 --script "res://tests/test_$suite.gd" *> $logPath
    $engineExit = $LASTEXITCODE
    Get-Content -LiteralPath $logPath -Tail 3
    if ($engineExit -ne 0 -or (Select-String -LiteralPath $logPath -Pattern 'SCRIPT ERROR:|FAIL:' -Quiet) -or -not (Select-String -LiteralPath $logPath -Pattern '^PASS:' -Quiet)) {
        throw "Suite $suite failed; see $logPath"
    }
}
