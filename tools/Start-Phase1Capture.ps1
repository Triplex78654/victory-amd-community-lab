<#
.SYNOPSIS
  Launches a controlled Phase 1 VIctory capture and saves the console transcript locally.
.DESCRIPTION
  Uses the existing victory-amd/scripts/play.ps1 launcher. It does not modify the engine,
  game files, shader caches or persistent settings. The transcript stays in Community Lab/out/.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$EngineRepo,
    [Parameter(Mandatory = $true)][string]$GameExe,
    [ValidateSet('Throughput', 'Profiled', 'Locked30')][string]$Mode = 'Throughput',
    [ValidateSet('diag', 'release')][string]$Build = 'diag'
)

$ErrorActionPreference = 'Stop'
$labRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$engineRoot = (Resolve-Path -LiteralPath $EngineRepo).Path
$gamePath = (Resolve-Path -LiteralPath $GameExe).Path
$playScript = Join-Path $engineRoot 'scripts\play.ps1'

if (-not (Test-Path -LiteralPath $playScript -PathType Leaf)) {
    throw "Could not find scripts\play.ps1 under EngineRepo."
}
$victoryExe = Join-Path $engineRoot "target\$Build\victory.exe"
if (-not (Test-Path -LiteralPath $victoryExe -PathType Leaf)) {
    throw "Could not find target\$Build\victory.exe. Build the engine first."
}

$outDir = Join-Path $labRoot 'out'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$transcript = Join-Path $outDir "phase1-$($Mode.ToLowerInvariant())-$stamp.log"

$more = @{
    VICTORY_LOG = 'info'
    VICTORY_TIMER_LOG = '1'
}
switch ($Mode) {
    'Throughput' {
        # Source-documented: zero means Victory does not wait for its frame interval.
        $more.VICTORY_FRAME_INTERVAL_MS = '0'
    }
    'Profiled' {
        $more.VICTORY_FRAME_INTERVAL_MS = '0'
        $more.VICTORY_PHASE2_PROFILE = '1'
    }
    'Locked30' {
        # Mirrors the installer-generated launcher's 30 FPS interval.
        $more.VICTORY_FRAME_INTERVAL_MS = '33.333'
        $more.VICTORY_FPS_CAP = '30'
    }
}

Write-Host "Mode: $Mode"
Write-Host "Build: $Build"
Write-Host "Transcript: $transcript"
Write-Host 'Keep this PowerShell window open while the game runs.'
Write-Host 'Use the same route and settings for every measured run.'
Write-Host 'Frame-time capture must be done separately with PresentMon or CapFrameX.'

$exitCode = 0
Start-Transcript -LiteralPath $transcript -Force | Out-Null
try {
    & $playScript -Exe $gamePath -Build $Build -More $more
    if ($null -ne $LASTEXITCODE) { $exitCode = $LASTEXITCODE }
}
catch {
    Write-Error $_
    $exitCode = 1
}
finally {
    Stop-Transcript | Out-Null
}

Write-Host "Capture transcript saved locally: $transcript"
Write-Host "Victory exit code: $exitCode"
exit $exitCode
