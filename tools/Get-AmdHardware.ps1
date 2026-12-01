<#
.SYNOPSIS
  Shows what the Lab detects on this PC: AMD GPU (model, architecture, VRAM, Adrenalin driver),
  CPU, RAM and Windows version. Read-only, nothing is sent anywhere.
.EXAMPLE
  .\tools\Get-AmdHardware.ps1          # readable list
  .\tools\Get-AmdHardware.ps1 -Json    # JSON
#>
param([switch]$Json)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'LabCore.ps1')
$hw = Get-LabHardware
if ($Json) { $hw | ConvertTo-Json -Depth 4; return }
$g = $hw.gpu
if ($g) {
    Write-Host "GPU            : $($g.name) (device $($g.device_id))"
    Write-Host "Architecture   : $(if ($g.architecture) { "$($g.architecture) / $($g.family)" } else { 'not recognised' })"
    Write-Host "VRAM           : $(if ($g.vram_mb) { "$($g.vram_mb) MB" } else { 'not available' })"
    Write-Host "AMD driver     : Adrenalin $(if ($g.driver_adrenalin) { $g.driver_adrenalin } else { 'not available' }) (Windows driver $($g.driver_windows))"
} else {
    Write-Host 'GPU            : no AMD GPU found' -ForegroundColor Yellow
}
Write-Host "CPU            : $($hw.cpu) ($($hw.cpu_cores) cores / $($hw.cpu_threads) threads)"
Write-Host "RAM            : $($hw.ram_gb) GB $(if ($hw.ram_speed_mts) { "@ $($hw.ram_speed_mts) MT/s" })"
Write-Host "Windows        : $($hw.windows)"
