<#
.SYNOPSIS
  Turns one VIctory session (frame-times CSV, optional run log and launcher settings) into a
  report: JSON + CSV + Markdown. Shows the report first and writes it only after you say yes.

.DESCRIPTION
  Reads files VIctory already writes. It never starts VIctory or a game, never uploads anything,
  and never invents a value: what it cannot find is listed under "not available".
  Paths, your Windows user name, computer name and e-mail addresses are removed; if anything
  personal is still found, nothing is written.

.EXAMPLE
  .\tools\Measure-VictoryRun.ps1 -FramesCsv ..\logs\frames-20261201-175326.csv `
      -Log ..\logs\run-20261201-175326.log -Settings ..\logs\settings-20261201-175326.txt `
      -VictoryVersion 'v2026.11.30.7' -Label 'beach-route' -CacheState warm -SkipSeconds 30
#>
param(
    [Parameter(Mandatory = $true)][string]$FramesCsv,
    [string]$Log,
    [string]$Settings,
    [Parameter(Mandatory = $true)][string]$VictoryVersion,
    [string]$Label = 'run',
    [string]$Scenario = '',
    [ValidateSet('warm', 'cold', 'unknown')][string]$CacheState = 'unknown',
    [double]$SkipSeconds = 0,
    [string]$Notes = '',
    [string]$OutDir = (Join-Path $PSScriptRoot '..\out'),
    [switch]$IncludeIdle,
    # Skip the hardware scan (for analysing a run from another PC: the hardware stays "not available").
    [switch]$NoHardware,
    # Write without asking (scripts and tests). You are still responsible for reading the result.
    [switch]$Yes
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'LabCore.ps1')

$missing = New-Object System.Collections.Generic.List[string]
$frames = Measure-LabFrameTimes -Path $FramesCsv -SkipSeconds $SkipSeconds -IncludeIdle:$IncludeIdle
if (-not $frames.draws_column_present) { $missing.Add('idle-frame filtering (CSV has no draws column)') }

$logData = $null
if ($Log) { $logData = Read-LabVictoryLog -Path $Log; $logData.adapter = Protect-LabText $logData.adapter }
else { $missing.Add('engine log counters (no -Log given): shaders, pipelines, memory pressure, upscaler version') }

$set = $null
if ($Settings) { $set = Read-LabSettings -Path $Settings } else { $missing.Add('launcher settings (no -Settings given)') }

if ($NoHardware) {
    $hw = [ordered]@{ gpu = $null; cpu = $null; cpu_cores = $null; cpu_threads = $null; ram_gb = $null; ram_speed_mts = $null; windows = $null }
    $missing.Add('hardware (-NoHardware)')
} else {
    $hw = Get-LabHardware
    if ($null -eq $hw.gpu) { $missing.Add('AMD GPU (none found in the display-adapter registry)') }
    elseif ($null -eq $hw.gpu.driver_adrenalin) { $missing.Add('Adrenalin driver version (RadeonSoftwareVersion not in the registry)') }
}

$console = $null; $upscaler = $null; $fgLog = $null; $values = $null
if ($logData) { $console = $logData.console_profile; $fgLog = $logData.frame_generation; if ($logData.upscaler_version) { $upscaler = "FSR $($logData.upscaler_version)" } }
if ($set) {
    $values = $set.values
    if (-not $console -and $values.Contains('console')) { $console = $values['console'] }
    if ($values.Contains('VICTORY_FSR_PC') -and $values['VICTORY_FSR_PC'] -eq '0') { $upscaler = "the game's own (PC FSR off)" }
}
if (-not $upscaler) { $missing.Add('upscaler version') }
$fg = Get-LabFrameGeneration $values $fgLog
if (-not $fg) { $missing.Add('frame generation setting') }
$missing.Add('displayed FPS with frame generation (the CSV holds VIctory frames only; use PresentMon for displayed frames)')
$missing.Add('GPU busy time and shader compile time (VIctory does not log them at info level)')

$report = [ordered]@{
    schema        = $script:SchemaId
    created_utc   = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', $script:Inv)
    declarative   = $true
    certified     = $false
    hardware      = $hw
    victory       = [ordered]@{
        version          = Protect-LabText $VictoryVersion
        console_profile  = $console
        upscaler         = $upscaler
        frame_generation = $fg
        launcher_summary = if ($set) { $set.launcher_summary } else { @() }
        settings         = $values
        settings_with_paths_removed = if ($set) { $set.path_values_removed } else { @() }
    }
    test          = [ordered]@{
        label        = Protect-LabText $Label
        scenario     = Protect-LabText $Scenario
        cache_state  = $CacheState
        skip_seconds = $SkipSeconds
        idle_frames_included = [bool]$IncludeIdle
        notes        = Protect-LabText $Notes
    }
    frames        = $frames
    log           = $logData
    not_available = $missing.ToArray()
}

$json = $report | ConvertTo-Json -Depth 6
$md = ConvertTo-LabMarkdown $report
$leaks = @(Find-LabPrivateData ($json + "`n" + $md))
if ($leaks.Count) { throw "Not written: the report still contains personal data ($($leaks -join ', ')). Edit -Label/-Scenario/-Notes or report the bug." }

Write-Host ''
Write-Host '----- report preview (Markdown) -----' -ForegroundColor Cyan
Write-Host $md
Write-Host '----- end of preview -----' -ForegroundColor Cyan
if (-not $Yes) {
    $answer = Read-Host 'Write this report (JSON, CSV, Markdown) to disk? Nothing is uploaded. [y/N]'
    if ($answer -notmatch '^(y|yes|o|oui)$') { Write-Host 'Nothing written.'; return }
}

$gpuSlug = 'unknown-gpu'
if ($hw.gpu -and $hw.gpu.name) { $gpuSlug = ($hw.gpu.name -replace '(?i)amd|radeon', '' -replace '[^A-Za-z0-9]+', '-').Trim('-').ToLowerInvariant() }
$labelSlug = (($Label -replace '[^A-Za-z0-9]+', '-').Trim('-').ToLowerInvariant())
if (-not $labelSlug) { $labelSlug = 'run' }
$stem = "$((Get-Date).ToString('yyyy-MM-dd', $script:Inv))-$gpuSlug-$labelSlug"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding($false)
$base = Join-Path (Resolve-Path -LiteralPath $OutDir).ProviderPath $stem
[IO.File]::WriteAllText("$base.json", $json, $utf8)
[IO.File]::WriteAllText("$base.md", $md + "`n", $utf8)
$csv = (ConvertTo-LabCsvRow $report | ConvertTo-Csv -NoTypeInformation) -join "`n"
[IO.File]::WriteAllText("$base.csv", $csv + "`n", $utf8)
Write-Host "Written: $stem.json / .csv / .md in $OutDir" -ForegroundColor Green
Write-Host 'To share it: copy the .json and .md into reports/<family>/ and open a pull request (see CONTRIBUTING.md).'
