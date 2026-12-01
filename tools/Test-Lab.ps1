<#
.SYNOPSIS
  Self-test of the Lab: statistics, log parsing, privacy filter, the full report pipeline on
  invented sample files, and a scan of the repository for files that must never be published.
  Exit code 0 = all passed.
#>
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'LabCore.ps1')
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).ProviderPath
$script:failed = 0; $script:passed = 0
function Assert-Lab([bool]$Condition, [string]$What) {
    if ($Condition) { $script:passed++ } else { $script:failed++; Write-Host "FAIL: $What" -ForegroundColor Red }
}

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("victory-lab-test-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    # 1. Frame statistics on known numbers: 2 idle frames, then 97 x 33.3 ms, 2 x 100 ms, 1 x 500 ms.
    $lines = @('elapsed_s,dt_ms,draws', '0.5,1000,0', '1.5,1000,0')
    $t = 2.0
    for ($i = 0; $i -lt 97; $i++) { $t += 0.0333; $lines += ('{0},33.3,500' -f $t.ToString($script:Inv)) }
    $lines += '6,100,500'; $lines += '6.1,100,500'; $lines += '6.6,500,500'
    $csv = Join-Path $tmp 'frames.csv'
    [IO.File]::WriteAllLines($csv, [string[]]$lines)
    $f = Measure-LabFrameTimes -Path $csv
    Assert-Lab ($f.frames -eq 100) "frames counted: $($f.frames)"
    Assert-Lab ($f.excluded_idle_frames -eq 2) 'idle frames left out'
    Assert-Lab ($f.avg_frametime_ms -eq 39.3) "average frame time: $($f.avg_frametime_ms)"
    Assert-Lab ($f.min_fps -eq 2) "min fps: $($f.min_fps)"
    Assert-Lab ($f.low_1pct_fps -eq 2) "1% low: $($f.low_1pct_fps)"
    Assert-Lab ($f.p95_ms -eq 33.3) "p95: $($f.p95_ms)"
    Assert-Lab ($f.p99_ms -eq 100) "p99: $($f.p99_ms)"
    Assert-Lab ($f.frames_over_50ms -eq 3 -and $f.frames_over_100ms -eq 1 -and $f.frames_over_250ms -eq 1) 'stutter thresholds'
    $all = Measure-LabFrameTimes -Path $csv -IncludeIdle
    Assert-Lab ($all.frames -eq 102) '-IncludeIdle keeps idle frames'
    $late = Measure-LabFrameTimes -Path $csv -SkipSeconds 6
    Assert-Lab ($late.frames -eq 3) "-SkipSeconds: $($late.frames)"
    $bad = Join-Path $tmp 'bad.csv'
    [IO.File]::WriteAllLines($bad, [string[]]@('a,b', '1,2'))
    $threw = $false; try { Measure-LabFrameTimes -Path $bad | Out-Null } catch { $threw = $true }
    Assert-Lab $threw 'a CSV without dt_ms is refused'

    # 2. Log counters.
    $l = Read-LabVictoryLog -Path (Join-Path $repo 'tests\fixtures\sample-run.log')
    Assert-Lab ($l.adapter -eq 'AMD Radeon RX 7800 XT' -and $l.adapter_device_id -eq '747E' -and $l.adapter_vram_mb -eq 16368) 'adapter'
    Assert-Lab ($l.upscaler_version -eq '3.1.5') "upscaler: $($l.upscaler_version)"
    Assert-Lab ($l.frame_generation -eq 'FSR 3 FG') "frame generation: $($l.frame_generation)"
    Assert-Lab ($l.vram_tier -eq '16GB' -and $l.vram_budget_mb -eq 15450 -and $l.console_profile -eq 'Xbox Series S') 'VRAM policy'
    Assert-Lab ($l.shader_translations -eq 2 -and $l.shader_translation_failures -eq 1) 'shader counters'
    Assert-Lab ($l.host_pipelines_made -eq 1 -and $l.host_pipelines_refused -eq 1) 'pipeline counters'
    Assert-Lab ($l.pipeline_waits -eq 2 -and $l.pipeline_wait_ms_total -eq 150) 'pipeline waits'
    Assert-Lab ($l.stats_reports -eq 2 -and $l.stats_reports_with_dropped_draws -eq 1) 'dropped draws'
    Assert-Lab ($l.emergency_memory_reclaims -eq 2 -and $l.emergency_reclaims_freeing_less_than_nothing -eq 1) 'memory reclaims'
    Assert-Lab ($l.textures_refused_no_room -eq 42 -and $l.textures_left_null_no_room -eq 7 -and $l.textures_made_without_top_levels -eq 5) 'texture counters'
    Assert-Lab ($l.lines_warn -eq 4 -and $l.lines_error -eq 1 -and $l.out_of_memory_mentions -eq 1) "log levels: $($l.lines_warn) warn"

    # 3. Settings: paths dropped, other values kept.
    $s = Read-LabSettings -Path (Join-Path $repo 'tests\fixtures\sample-settings.txt')
    Assert-Lab ($s.values['VICTORY_FIDELITYFX_FRAMEGEN'] -eq '1' -and $s.values['console'] -eq 'series-s') 'settings values kept'
    Assert-Lab (-not $s.values.Contains('VICTORY_GAME_DIR') -and ($s.path_values_removed -contains 'VICTORY_CACHE_DIR')) 'path settings dropped'
    Assert-Lab ($s.launcher_summary.Count -eq 2) 'launcher summary lines'
    Assert-Lab ((Get-LabFrameGeneration $s.values $null) -eq 'FSR 3 FG') 'frame generation from settings'

    # 4. Privacy filter.
    $dirty = "C:\Users\$env:USERNAME\x.log D:\Games\a b \\srv\share\f bob@example.com $env:COMPUTERNAME $env:USERNAME"
    $clean = Protect-LabText $dirty
    Assert-Lab (@(Find-LabPrivateData $clean).Count -eq 0) "privacy filter left: $clean"
    Assert-Lab (@(Find-LabPrivateData 'see C:\Users\someone\file').Count -gt 0) 'privacy check finds a path'

    # 5. Architecture table.
    Assert-Lab ((Get-LabAmdArchitecture '73DF' '') -eq 'RDNA2') 'RX 6750 XT id'
    Assert-Lab ((Get-LabAmdArchitecture '743F' '') -eq 'RDNA2') 'Navi 24 id'
    Assert-Lab ((Get-LabAmdArchitecture '744C' '') -eq 'RDNA3') 'RX 7900 XTX id'
    Assert-Lab ((Get-LabAmdArchitecture '7550' '') -eq 'RDNA4') 'RX 9070 XT id'
    Assert-Lab ((Get-LabAmdArchitecture 'FFFF' 'AMD Radeon RX 9060 XT') -eq 'RDNA4') 'name fallback'
    Assert-Lab ($null -eq (Get-LabAmdArchitecture '15BF' 'AMD Radeon 780M Graphics')) 'unknown stays unknown'

    # 6. Whole pipeline on the samples, then the comparison table.
    $out = Join-Path $tmp 'out'
    & (Join-Path $PSScriptRoot 'Measure-VictoryRun.ps1') -FramesCsv $csv -Log (Join-Path $repo 'tests\fixtures\sample-run.log') `
        -Settings (Join-Path $repo 'tests\fixtures\sample-settings.txt') -VictoryVersion 'test' -Label 'self test' `
        -OutDir $out -NoHardware -Yes *> $null
    $written = @(Get-ChildItem -LiteralPath $out -File)
    Assert-Lab ($written.Count -eq 3) "report files written: $($written.Count)"
    $text = ($written | ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw }) -join "`n"
    Assert-Lab ($text -notmatch '(?i)alice') 'sample user name not in the report'
    Assert-Lab (@(Find-LabPrivateData $text).Count -eq 0) 'report passes the privacy check'
    Assert-Lab ($text -match 'Processor / 12 threads / 32 GB') 'pipes in values do not break Markdown tables'
    $j = Get-Content -LiteralPath ($written | Where-Object Extension -eq '.json').FullName -Raw | ConvertFrom-Json
    Assert-Lab ($j.schema -eq $script:SchemaId -and $j.declarative -eq $true -and $j.certified -eq $false) 'JSON header'
    Assert-Lab ($j.frames.avg_fps -eq 25.44 -and $j.victory.upscaler -eq 'FSR 3.1.5') "JSON values: $($j.frames.avg_fps) / $($j.victory.upscaler)"
    Assert-Lab (@($j.not_available | Where-Object { $_ -like 'hardware*' }).Count -eq 1) 'missing hardware is listed, not invented'

    $reports = Join-Path $tmp 'reports\rx-7000'
    New-Item -ItemType Directory -Force -Path $reports | Out-Null
    Copy-Item ($written | Where-Object Extension -ne '.csv').FullName $reports
    $results = Join-Path $tmp 'RESULTS.md'
    [IO.File]::WriteAllText($results, "# R`n<!-- results:start -->`nold`n<!-- results:end -->`n")
    & (Join-Path $PSScriptRoot 'Compare-Reports.ps1') -ReportsDir (Join-Path $tmp 'reports') -ResultsFile $results -Csv (Join-Path $tmp 'all.csv') *> $null
    $r = Get-Content -LiteralPath $results -Raw
    Assert-Lab ($r -match '1 report\(s\)' -and $r -notmatch 'old' -and $r -match '25\.4') 'RESULTS.md table'

    # 7. Hardware scan runs on any PC (values may be null, never invented).
    $hw = Get-LabHardware
    Assert-Lab ($hw.Contains('gpu') -and $hw.Contains('cpu')) 'hardware scan'

    # 8. Repository scan: nothing that must never be published.
    $forbidden = '(?i)\.(exe|dll|sys|so|dylib|rpf|xvc|xvd|msixvc|pak|iso|bin|img|key|pfx|pem|log|dmp|zip|7z|rar)$'
    $files = @(Get-ChildItem -LiteralPath $repo -Recurse -File -Force | Where-Object { $_.FullName -notmatch '[\\/](\.git|out)[\\/]' })
    foreach ($file in $files) {
        $rel = $file.FullName.Substring($repo.Length + 1)
        $isFixture = $rel -like 'tests\fixtures\*'
        if (-not $isFixture) { Assert-Lab ($file.Name -notmatch $forbidden) "forbidden file type: $rel" }
        Assert-Lab ($file.Length -lt 1MB) "file over 1 MB: $rel"
        if (-not $isFixture -and $file.Extension -match '(?i)\.(md|json|csv|ps1|txt|yml|yaml)$') {
            $c = Get-Content -LiteralPath $file.FullName -Raw
            if ($null -eq $c) { continue }
            Assert-Lab ($c -notmatch '(?i)[A-Z]:\\Users\\(?!<|alice|someone|\$env)') "personal path in $rel"
            if ($env:USERNAME -and $env:USERNAME.Length -ge 3) { Assert-Lab ($c -notmatch ('(?i)\b' + [regex]::Escape($env:USERNAME) + '\b')) "user name in $rel" }
            $mails = @([regex]::Matches($c, '[\w.+-]+@[\w-]+\.[\w.-]+') | ForEach-Object { $_.Value } | Where-Object { $_ -notmatch '(?i)@(example\.com|users\.noreply\.github\.com)$' })
            Assert-Lab ($mails.Count -eq 0) "e-mail address in ${rel}: $($mails -join ', ')"
        }
    }
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "$script:passed passed, $script:failed failed"
if ($script:failed) { exit 1 }
