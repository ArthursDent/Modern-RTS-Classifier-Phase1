param(
    [switch]$Rendered,
    [switch]$Physics,
    [switch]$BunkerComparison,
    [switch]$TargetComparison,
    [switch]$SightComparison,
    [switch]$ObserverComparison,
    [switch]$BuildingComparison,
    [ValidatePattern('^[a-z0-9-]*$')][string]$TagSuffix = '',
    [string]$Godot = 'C:/Users/Andrew/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe'
)
$ErrorActionPreference = 'Stop'
if (@($BunkerComparison,$TargetComparison,$SightComparison,$ObserverComparison,$BuildingComparison).Where({ $_.IsPresent }).Count -gt 1) { throw 'Choose one comparison per run' }
if ($BunkerComparison -or $TargetComparison -or $SightComparison -or $ObserverComparison -or $BuildingComparison) { $Physics = $true }
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$tag = if ($Rendered) { 'rendered' } else { 'headless' }
$stem = if ($Physics) { 'theatre-physics-profile' } else { "theatre-baseline-$tag" }
if ($BunkerComparison) { $stem = 'theatre-bunker-comparison' }
if ($TargetComparison) { $stem = 'theatre-target-comparison' }
if ($SightComparison) { $stem = 'theatre-sight-comparison' }
if ($ObserverComparison) { $stem = 'theatre-observer-comparison' }
if ($BuildingComparison) { $stem = 'theatre-building-comparison' }
if ($TagSuffix) { $stem = "$stem-$TagSuffix" }
$resultPath = "outputs/$stem.json"
$runStarted = [DateTime]::UtcNow
$metadata = [ordered]@{
    utc = [DateTime]::UtcNow.ToString('o')
    revision = (git rev-parse HEAD)
    dirty = @(git status --porcelain)
    power = @(powercfg /getactivescheme)
    godot = $Godot
    command_mode = $tag
    profile = if ($Physics) { 'physics_stages' } else { 'travel_and_frames' }
    note = 'Power scheme captured; AC/battery state, thermal state and background workload are uncontrolled.'
}
$metadata | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath "outputs/$stem-environment.json" -Encoding UTF8
$driver = if ($Physics) { 'res://tools/theatre_physics_profile.gd' } else { 'res://tools/theatre_baseline.gd' }
$engineArgs = @('--path', '.', '--rendering-method', 'gl_compatibility', '--resolution', '1280x720', '--script', $driver)
if (-not $Rendered) { $engineArgs = @('--headless') + $engineArgs }
$engineArgs += @('--', "output=res://$resultPath")
if ($BunkerComparison) { $engineArgs += 'compare_bunker' }
if ($TargetComparison) { $engineArgs += 'compare_target' }
if ($SightComparison) { $engineArgs += 'compare_sight' }
if ($ObserverComparison) { $engineArgs += 'compare_observers' }
if ($BuildingComparison) { $engineArgs += 'compare_buildings' }
$ErrorActionPreference = 'Continue' # Preserve native stderr in the log, then check the exit code.
& $Godot @engineArgs *> "outputs/$stem.log"
$engineExit = $LASTEXITCODE
$ErrorActionPreference = 'Stop'
Get-Content -LiteralPath "outputs/$stem.log" -Tail 16
if ($engineExit -ne 0) { throw "Baseline failed (exit $engineExit); see outputs/$stem.log" }
if (-not (Test-Path -LiteralPath $resultPath)) { throw 'No baseline result written' }
if ((Get-Item -LiteralPath $resultPath).LastWriteTimeUtc -lt $runStarted) { throw 'Baseline did not replace the previous result' }
$baselineResult = Get-Content -LiteralPath $resultPath -Raw | ConvertFrom-Json
if ($baselineResult.failures.Count -gt 0) { throw 'Baseline acceptance checks failed' }
if (Select-String -LiteralPath "outputs/$stem.log" -Pattern 'SCRIPT ERROR:' -Quiet) { throw 'Baseline log contains a script error' }
