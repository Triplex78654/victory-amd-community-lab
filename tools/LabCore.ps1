# Shared functions of the VIctory AMD Community Lab tools.
# Windows PowerShell 5.1 or PowerShell 7, no extra modules. Dot-source it: . "$PSScriptRoot\LabCore.ps1"
# Reads only text files VIctory already writes (frame-times CSV, run log, launcher settings).
# Never measures anything itself, never guesses: a value it cannot find is $null.

Set-StrictMode -Version 2.0
$script:Inv = [Globalization.CultureInfo]::InvariantCulture
$script:SchemaId = 'victory-amd-lab/1'

function Format-LabNumber($Value, [int]$Digits = 1) {
    if ($null -eq $Value) { return 'n/a' }
    return ([double]$Value).ToString("F$Digits", $script:Inv)
}


function Protect-LabCsvText([object]$Value) {
    if ($Value -is [string] -and $Value -match '^\s*[=+\-@]') { return "'$Value" }
    return $Value
}

function ConvertTo-LabMarkdownCell([object]$Value) {
    if ($null -eq $Value -or "$Value" -eq '') { return 'n/a' }
    $text = [regex]::Replace("$Value", '[\r\n\t]+', ' ')
    $escaped = '\`*_{}[]<>!|'
    $builder = New-Object System.Text.StringBuilder
    foreach ($ch in $text.ToCharArray()) {
        if ($escaped.IndexOf($ch) -ge 0) { [void]$builder.Append('\') }
        [void]$builder.Append($ch)
    }
    return $builder.ToString()
}

function Get-LabRounded($Value, [int]$Digits = 2) {
    if ($null -eq $Value) { return $null }
    return [math]::Round([double]$Value, $Digits)
}

# Nearest-rank percentile of an ascending array.
function Get-LabPercentile([double[]]$Sorted, [double]$Percent) {
    if ($Sorted.Count -eq 0) { return $null }
    $rank = [int][math]::Ceiling($Percent / 100 * $Sorted.Count)
    if ($rank -lt 1) { $rank = 1 }
    return $Sorted[$rank - 1]
}

# Average FPS of the slowest $Percent % of frames (at least one frame).
function Get-LabLowFps([double[]]$Sorted, [double]$Percent) {
    $n = $Sorted.Count
    if ($n -eq 0) { return $null }
    $worst = [int][math]::Max(1, [math]::Ceiling($n * $Percent / 100))
    $sum = 0.0
    for ($i = $n - $worst; $i -lt $n; $i++) { $sum += $Sorted[$i] }
    return 1000.0 / ($sum / $worst)
}

# Frame statistics from VIctory's VICTORY_FRAME_TIMES_FILE (columns elapsed_s, dt_ms, draws).
# Frames with draws = 0 (loading screens, black frames) are left out unless -IncludeIdle.
function Measure-LabFrameTimes {
    param([Parameter(Mandatory = $true)][string]$Path, [double]$SkipSeconds = 0, [switch]$IncludeIdle)
    $rows = @(Import-Csv -LiteralPath $Path)
    if ($rows.Count -eq 0) { throw "frame-times CSV is empty: $Path" }
    $cols = $rows[0].PSObject.Properties.Name
    if ($cols -notcontains 'elapsed_s' -or $cols -notcontains 'dt_ms') {
        throw "not a VIctory frame-times CSV (needs elapsed_s and dt_ms columns): $Path"
    }
    $hasDraws = $cols -contains 'draws'
    $times = New-Object System.Collections.Generic.List[double]
    $idle = 0; $warmup = 0
    foreach ($r in $rows) {
        $t = [double]::Parse($r.elapsed_s, $script:Inv)
        $dt = [double]::Parse($r.dt_ms, $script:Inv)
        if ($t -lt $SkipSeconds) { $warmup++; continue }
        if (-not $IncludeIdle -and $hasDraws -and [int]$r.draws -eq 0) { $idle++; continue }
        $times.Add($dt)
    }
    $a = $times.ToArray()
    if ($a.Count -eq 0) { throw 'no frames left after filtering (all idle or inside -SkipSeconds)' }
    [Array]::Sort($a)
    $n = $a.Count
    $sum = 0.0
    foreach ($x in $a) { $sum += $x }
    $avg = $sum / $n
    $median = Get-LabPercentile $a 50
    $over = { param($ms) @($a | Where-Object { $_ -gt $ms }).Count }
    $atLeast = { param($ms) @($a | Where-Object { $_ -ge $ms }).Count }
    $durationS = $sum / 1000
    $over100 = & $over 100
    return [ordered]@{
        source_rows                 = $rows.Count
        frames                      = $n
        excluded_idle_frames        = $idle
        excluded_warmup_frames      = $warmup
        draws_column_present        = $hasDraws
        duration_s                  = Get-LabRounded $durationS 1
        avg_fps                     = Get-LabRounded (1000 / $avg)
        min_fps                     = Get-LabRounded (1000 / $a[$n - 1])
        low_1pct_fps                = Get-LabRounded (Get-LabLowFps $a 1)
        low_0_1pct_fps              = Get-LabRounded (Get-LabLowFps $a 0.1)
        avg_frametime_ms            = Get-LabRounded $avg
        p50_ms                      = Get-LabRounded $median
        p95_ms                      = Get-LabRounded (Get-LabPercentile $a 95)
        p99_ms                      = Get-LabRounded (Get-LabPercentile $a 99)
        max_ms                      = Get-LabRounded $a[$n - 1]
        frames_over_50ms            = & $over 50
        frames_over_100ms           = $over100
        frames_over_250ms           = & $over 250
        frames_over_2x_median       = & $atLeast (2 * $median)
        stutters_over_100ms_per_min = Get-LabRounded ($over100 / ($durationS / 60))
    }
}

# Counters from VIctory's run log (VICTORY_LOG_FILE, level info). Only numbers and versions are
# taken; no free text from the log ends up in a report except the adapter name.
function Read-LabVictoryLog {
    param([Parameter(Mandatory = $true)][string]$Path)
    $m = [ordered]@{
        adapter                          = $null
        adapter_device_id                = $null
        adapter_vram_mb                  = $null
        upscaler_version                 = $null
        frame_generation                 = $null
        console_profile                  = $null
        vram_tier                        = $null
        vram_budget_mb                   = $null
        lines_info                       = 0
        lines_warn                       = 0
        lines_error                      = 0
        shader_translations              = 0
        shader_translation_failures      = 0
        host_pipelines_made              = 0
        host_pipelines_refused           = 0
        pipeline_waits                   = 0
        pipeline_wait_ms_total           = 0
        stats_reports                    = 0
        stats_reports_with_dropped_draws = 0
        emergency_memory_reclaims        = 0
        emergency_reclaims_freeing_less_than_nothing = 0
        out_of_memory_mentions           = 0
        textures_refused_no_room         = $null
        textures_left_null_no_room       = $null
        textures_made_without_top_levels = $null
    }
    foreach ($line in [IO.File]::ReadLines((Resolve-Path -LiteralPath $Path).ProviderPath)) {
        if ($line -match '^\S+\s+(INFO|WARN|ERROR)\s') {
            switch ($Matches[1]) { 'INFO' { $m.lines_info++ } 'WARN' { $m.lines_warn++ } 'ERROR' { $m.lines_error++ } }
        }
        if ($line.Contains('E_OUTOFMEMORY')) { $m.out_of_memory_mentions++ }
        if ($line.Contains('shader translated')) { $m.shader_translations++; continue }
        if ($line.Contains('shader does not translate')) { $m.shader_translation_failures++; continue }
        if ($line.Contains('host pipeline refused')) { $m.host_pipelines_refused++; continue }
        if ($line.Contains('host pipeline shaders=')) { $m.host_pipelines_made++; continue }
        if ($line -match 'waited for its host pipeline.* ms=(\d+)') {
            $m.pipeline_waits++; $m.pipeline_wait_ms_total += [int64]$Matches[1]; continue
        }
        if ($line -match 'emergency GPU/commit reclaim finished.*commit_before_mb=(\d+) commit_after_mb=(\d+)') {
            $m.emergency_memory_reclaims++
            if ([int64]$Matches[2] -le [int64]$Matches[1]) { $m.emergency_reclaims_freeing_less_than_nothing++ }
            continue
        }
        if ($line -match ' fps, [\d.]+ ms/frame' -and $line -match 'dropped ([\d.]+) without a host pipeline') {
            $m.stats_reports++
            if ([double]::Parse($Matches[1], $script:Inv) -gt 0) { $m.stats_reports_with_dropped_draws++ }
            continue
        }
        if ($line.Contains('TEX_HEALTH')) {
            if ($line -match 'null_no_room=(\d+)') { $m.textures_left_null_no_room = [int64]$Matches[1] }
            if ($line -match 'refused_no_room=(\d+)') { $m.textures_refused_no_room = [int64]$Matches[1] }
            continue
        }
        if ($line -match 'since start: (\d+) made without their largest levels') {
            $m.textures_made_without_top_levels = [int64]$Matches[1]; continue
        }
        if ($null -eq $m.adapter -and $line -match 'host D3D12 adapter adapter="([^"]+)" vendor=0x[0-9a-fA-F]+ device=0x([0-9a-fA-F]+) vram_mb=(\d+)') {
            $m.adapter = $Matches[1]; $m.adapter_device_id = $Matches[2].ToUpperInvariant(); $m.adapter_vram_mb = [int]$Matches[3]; continue
        }
        if ($null -eq $m.upscaler_version -and $line -match 'selected PC upscaler.*version="([^"]+)"') {
            $m.upscaler_version = $Matches[1]; continue
        }
        if ($line -match "frame generation on the title's upscaled frames.*mode=`"?(\d)") {
            $m.frame_generation = if ($Matches[1] -eq '4') { 'FSR 4 FG' } else { 'FSR 3 FG' }; continue
        }
        if ($line -match 'FidelityFX frame generation: .*; off') { $m.frame_generation = 'off (failed to start)'; continue }
        if ($null -eq $m.vram_tier -and $line -match 'auto VRAM policy active tier="([^"]+)".*console="([^"]+)".*vram_budget_mb=(\d+)') {
            $m.vram_tier = $Matches[1]; $m.console_profile = $Matches[2]; $m.vram_budget_mb = [int]$Matches[3]; continue
        }
    }
    return $m
}

# The launcher's settings-<time>.txt: summary lines, then NAME=value. Values that look like paths
# are dropped (only their names are kept) so no folder or user name leaves the PC.
function Read-LabSettings {
    param([Parameter(Mandatory = $true)][string]$Path)
    $summary = New-Object System.Collections.Generic.List[string]
    $values = [ordered]@{}
    $dropped = New-Object System.Collections.Generic.List[string]
    foreach ($l in Get-Content -LiteralPath $Path) {
        if ($l -match '^([A-Za-z][A-Za-z0-9_]*)=(.*)$') {
            $name = $Matches[1]; $value = $Matches[2]
            if ($value -match '[\\/]|^[A-Za-z]:') { $dropped.Add($name) } else { $values[$name] = $value }
        } elseif ($l.Trim()) {
            $summary.Add((Protect-LabText $l.Trim()))
        }
    }
    return [ordered]@{ launcher_summary = $summary.ToArray(); values = $values; path_values_removed = $dropped.ToArray() }
}

# Removes personal data from free text: user/profile folders, any absolute path, e-mail addresses,
# the Windows user name and the computer name.
function Protect-LabText([string]$Text) {
    if ([string]::IsNullOrEmpty($Text)) { return $Text }
    $t = $Text
    foreach ($p in @($env:USERPROFILE, $env:LOCALAPPDATA, $env:APPDATA, $env:TEMP)) {
        if ($p) { $t = [regex]::Replace($t, [regex]::Escape($p), '<path>', 'IgnoreCase') }
    }
    $t = [regex]::Replace($t, '(?i)\b[A-Z]:\\[^\s"''<>|,;]*', '<path>')
    $t = [regex]::Replace($t, '\\\\[^\s"''<>|,;]+', '<path>')
    $t = [regex]::Replace($t, '[\w.+-]+@[\w-]+\.[\w.-]+', '<email>')
    foreach ($w in @($env:USERNAME, $env:COMPUTERNAME)) {
        if ($w -and $w.Length -ge 3) { $t = [regex]::Replace($t, '(?i)\b' + [regex]::Escape($w) + '\b', '<redacted>') }
    }
    return $t
}

# What still looks personal in a text about to be written. Empty = clean.
function Find-LabPrivateData([string]$Text) {
    $found = New-Object System.Collections.Generic.List[string]
    if ($Text -match '(?i)\b[A-Z]:\\\\?[A-Za-z0-9]') { $found.Add('absolute path') }
    if ($Text -match '[\w.+-]+@[\w-]+\.[\w.-]+') { $found.Add('e-mail address') }
    foreach ($w in @($env:USERNAME, $env:COMPUTERNAME)) {
        if ($w -and $w.Length -ge 3 -and $Text -match ('(?i)\b' + [regex]::Escape($w) + '\b')) { $found.Add("user or computer name '$w'") }
    }
    return $found.ToArray()
}

function Get-LabAmdArchitecture([string]$DeviceId, [string]$Name) {
    if ($DeviceId -match '^[0-9A-Fa-f]{4}$') {
        $d = [Convert]::ToInt32($DeviceId, 16)
        if ($d -eq 0x743F) { return 'RDNA2' } # Navi 24 (RX 6400 / 6500)
        if ($d -ge 0x7310 -and $d -le 0x736F) { return 'RDNA1' }
        if ($d -ge 0x73A0 -and $d -le 0x73FF) { return 'RDNA2' }
        if ($d -ge 0x7440 -and $d -le 0x748F) { return 'RDNA3' }
        if ($d -ge 0x7550 -and $d -le 0x759F) { return 'RDNA4' }
    }
    if ($Name -match 'RX\s*9\d{3}') { return 'RDNA4' }
    if ($Name -match 'RX\s*7\d{3}') { return 'RDNA3' }
    if ($Name -match 'RX\s*6\d{3}') { return 'RDNA2' }
    if ($Name -match 'RX\s*5\d{3}') { return 'RDNA1' }
    return $null
}

function Get-LabGpuFamily([string]$Architecture) {
    switch ($Architecture) {
        'RDNA4' { return 'RX 9000' }
        'RDNA3' { return 'RX 7000' }
        'RDNA2' { return 'RX 6000' }
        'RDNA1' { return 'RX 5000' }
    }
    return 'other'
}

# This PC's hardware, from WMI/CIM and the display-adapter registry keys. Nothing is sent anywhere.
# Serial numbers, board vendor IDs, user and computer names are not read.
function Get-LabHardware {
    $gpu = $null
    $classKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
    foreach ($k in @(Get-ChildItem -LiteralPath $classKey -ErrorAction SilentlyContinue)) {
        if ($k.PSChildName -notmatch '^\d{4}$') { continue }
        $p = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
        if (-not $p -or -not ($p.PSObject.Properties.Name -contains 'MatchingDeviceId')) { continue }
        if ($p.MatchingDeviceId -notmatch '(?i)VEN_1002&DEV_([0-9A-F]{4})') { continue }
        $dev = $Matches[1].ToUpperInvariant()
        $mem = $null
        if ($p.PSObject.Properties.Name -contains 'HardwareInformation.qwMemorySize') {
            $raw = $p.'HardwareInformation.qwMemorySize'
            if ($raw -is [byte[]]) { $mem = [BitConverter]::ToUInt64($raw, 0) } else { $mem = [uint64]$raw }
        }
        $prop = { param($n) if ($p.PSObject.Properties.Name -contains $n) { $p.$n } else { $null } }
        $cand = [ordered]@{
            name                  = & $prop 'DriverDesc'
            device_id             = $dev
            architecture          = $null
            family                = $null
            vram_mb               = if ($mem) { [int64]($mem / 1MB) } else { $null }
            driver_adrenalin      = & $prop 'RadeonSoftwareVersion'
            driver_windows        = & $prop 'DriverVersion'
        }
        $cand.architecture = Get-LabAmdArchitecture $dev $cand.name
        $cand.family = Get-LabGpuFamily $cand.architecture
        if ($null -eq $gpu -or [int64]$cand.vram_mb -gt [int64]$gpu.vram_mb) { $gpu = $cand }
    }
    $cpu = @(Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue)
    $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $dimms = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue | Where-Object { $_.ConfiguredClockSpeed })
    $nt = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
    $cores = $null; $threads = $null
    if ($cpu.Count) {
        $cores = ($cpu | Measure-Object NumberOfCores -Sum).Sum
        $threads = ($cpu | Measure-Object NumberOfLogicalProcessors -Sum).Sum
    }
    $speed = $null
    if ($dimms.Count) { $speed = ($dimms | Measure-Object ConfiguredClockSpeed -Minimum).Minimum }
    $display = $null
    if ($nt -and ($nt.PSObject.Properties.Name -contains 'DisplayVersion')) { $display = $nt.DisplayVersion }
    return [ordered]@{
        gpu                 = $gpu
        cpu                 = if ($cpu.Count) { $cpu[0].Name.Trim() } else { $null }
        cpu_cores           = $cores
        cpu_threads         = $threads
        ram_gb              = if ($cs) { Get-LabRounded ($cs.TotalPhysicalMemory / 1GB) 1 } else { $null }
        ram_speed_mts       = $speed
        windows             = if ($os) { "$($os.Caption) $display (build $($os.BuildNumber))".Trim() } else { $null }
    }
}

function Get-LabFrameGeneration($SettingsValues, $LogValue) {
    if ($SettingsValues -and $SettingsValues.Contains('VICTORY_FIDELITYFX_FRAMEGEN')) {
        switch ([string]$SettingsValues['VICTORY_FIDELITYFX_FRAMEGEN']) {
            '0' { return 'off' } '1' { return 'FSR 3 FG' } '4' { return 'FSR 4 FG (falls back to FSR 3 FG if the driver refuses)' }
        }
    }
    return $LogValue
}

function ConvertTo-LabMarkdown($Report) {
    $h = $Report.hardware; $g = if ($h.gpu) { $h.gpu } else { @{ name = $null; device_id = $null; architecture = $null; family = $null; vram_mb = $null; driver_adrenalin = $null; driver_windows = $null } }; $f = $Report.frames; $l = $Report.log; $v = $Report.victory; $t = $Report.test
    $n = { param($x, $d = 1) Format-LabNumber $x $d }
    $s = { param($x) if ($null -eq $x -or "$x" -eq '') { 'n/a' } else { ("$x" -replace '\|', '/') } }
    $o = New-Object System.Collections.Generic.List[string]
    $o.Add("# VIctory AMD Community Lab report: $(& $s $g.name)")
    $o.Add('')
    $o.Add('> **Declarative, not certified.** Measured by a community member on their own PC with their own legally obtained game copy. One PC is not representative of every AMD card.')
    $o.Add('')
    $o.Add("Created (UTC): $($Report.created_utc) | Schema: ``$($Report.schema)``")
    $o.Add('')
    $o.Add('## Hardware')
    $o.Add('')
    $o.Add('| Item | Value |')
    $o.Add('|---|---|')
    $o.Add("| GPU | $(& $s $g.name) (device $(& $s $g.device_id), $(& $s $g.architecture), $(& $s $g.family)) |")
    $o.Add("| VRAM (dedicated) | $(& $s $g.vram_mb) MB |")
    $o.Add("| AMD driver | Adrenalin $(& $s $g.driver_adrenalin) (Windows driver $(& $s $g.driver_windows)) |")
    $o.Add("| CPU | $(& $s $h.cpu) ($(& $s $h.cpu_cores) cores / $(& $s $h.cpu_threads) threads) |")
    $o.Add("| RAM | $(& $s $h.ram_gb) GB @ $(& $s $h.ram_speed_mts) MT/s |")
    $o.Add("| Windows | $(& $s $h.windows) |")
    $o.Add('')
    $o.Add('## Test')
    $o.Add('')
    $o.Add('| Item | Value |')
    $o.Add('|---|---|')
    $o.Add("| VIctory version | $(& $s $v.version) |")
    $o.Add("| Console profile | $(& $s $v.console_profile) |")
    $o.Add("| Upscaler | $(& $s $v.upscaler) |")
    $o.Add("| Frame generation | $(& $s $v.frame_generation) |")
    $o.Add("| Launcher summary | $(& $s (($v.launcher_summary) -join ' / ')) |")
    $o.Add("| Label | $(& $s $t.label) |")
    $o.Add("| Scenario | $(& $s $t.scenario) |")
    $o.Add("| Shader/pipeline cache | $(& $s $t.cache_state) |")
    $o.Add("| Warm-up skipped | $(& $s $t.skip_seconds) s |")
    $o.Add('')
    if ($f) {
        $o.Add('## Frame times (VIctory frames; generated FG frames are not in this CSV)')
        $o.Add('')
        $o.Add('| Metric | Value |')
        $o.Add('|---|---|')
        $o.Add("| Frames counted | $($f.frames) over $(& $n $f.duration_s) s ($($f.excluded_idle_frames) idle frames, $($f.excluded_warmup_frames) warm-up frames left out) |")
        $o.Add("| Average FPS | $(& $n $f.avg_fps) |")
        $o.Add("| 1% low FPS | $(& $n $f.low_1pct_fps) |")
        $o.Add("| 0.1% low FPS | $(& $n $f.low_0_1pct_fps) |")
        $o.Add("| Minimum FPS | $(& $n $f.min_fps) |")
        $o.Add("| Average frame time | $(& $n $f.avg_frametime_ms) ms |")
        $o.Add("| p50 / p95 / p99 | $(& $n $f.p50_ms) / $(& $n $f.p95_ms) / $(& $n $f.p99_ms) ms |")
        $o.Add("| Worst frame | $(& $n $f.max_ms 0) ms |")
        $o.Add("| Frames > 50 / 100 / 250 ms | $($f.frames_over_50ms) / $($f.frames_over_100ms) / $($f.frames_over_250ms) |")
        $o.Add("| Frames > 2x median | $($f.frames_over_2x_median) |")
        $o.Add("| Stutters > 100 ms per minute | $(& $n $f.stutters_over_100ms_per_min 2) |")
        $o.Add('')
    }
    if ($l) {
        $o.Add('## Engine log counters')
        $o.Add('')
        $o.Add('| Counter | Value |')
        $o.Add('|---|---|')
        $o.Add("| Adapter seen by VIctory | $(& $s $l.adapter) ($(& $s $l.adapter_vram_mb) MB) |")
        $o.Add("| VRAM budget at start / tier | $(& $s $l.vram_budget_mb) MB / $(& $s $l.vram_tier) |")
        $o.Add("| Shaders translated / failed | $($l.shader_translations) / $($l.shader_translation_failures) |")
        $o.Add("| Host pipelines made / refused | $($l.host_pipelines_made) / $($l.host_pipelines_refused) |")
        $o.Add("| Waits for a pipeline (count / total ms) | $($l.pipeline_waits) / $($l.pipeline_wait_ms_total) |")
        $o.Add("| Stats reports with draws dropped for want of a pipeline | $($l.stats_reports_with_dropped_draws) of $($l.stats_reports) |")
        $o.Add("| Emergency memory reclaims (of which freed nothing) | $($l.emergency_memory_reclaims) ($($l.emergency_reclaims_freeing_less_than_nothing)) |")
        $o.Add("| Texture uploads refused for lack of VRAM room | $(& $s $l.textures_refused_no_room) |")
        $o.Add("| Textures left empty for lack of room | $(& $s $l.textures_left_null_no_room) |")
        $o.Add("| Textures made without their top levels | $(& $s $l.textures_made_without_top_levels) |")
        $o.Add("| E_OUTOFMEMORY mentions | $($l.out_of_memory_mentions) |")
        $o.Add("| Log lines info / warn / error | $($l.lines_info) / $($l.lines_warn) / $($l.lines_error) |")
        $o.Add('')
    }
    if ($Report.not_available.Count) {
        $o.Add('## Not available in this report')
        $o.Add('')
        foreach ($x in $Report.not_available) { $o.Add("- $x") }
        $o.Add('')
    }
    if ($t.notes) {
        $o.Add('## Notes')
        $o.Add('')
        $o.Add($t.notes)
        $o.Add('')
    }
    return ($o -join "`n")
}

function ConvertTo-LabCsvRow($Report) {
    $g = $Report.hardware.gpu; $f = $Report.frames; $l = $Report.log
    $get = { param($obj, $k) if ($obj -and $obj.Contains($k)) { $obj[$k] } else { $null } }
    $row = [ordered]@{
        created_utc            = $Report.created_utc
        gpu                    = & $get $g 'name'
        architecture           = & $get $g 'architecture'
        vram_mb                = & $get $g 'vram_mb'
        driver_adrenalin       = & $get $g 'driver_adrenalin'
        cpu                    = $Report.hardware.cpu
        ram_gb                 = $Report.hardware.ram_gb
        victory_version        = $Report.victory.version
        console_profile        = $Report.victory.console_profile
        upscaler               = $Report.victory.upscaler
        frame_generation       = $Report.victory.frame_generation
        label                  = $Report.test.label
        cache_state            = $Report.test.cache_state
        frames                 = & $get $f 'frames'
        avg_fps                = & $get $f 'avg_fps'
        low_1pct_fps           = & $get $f 'low_1pct_fps'
        min_fps                = & $get $f 'min_fps'
        p95_ms                 = & $get $f 'p95_ms'
        p99_ms                 = & $get $f 'p99_ms'
        stutters_100ms_per_min = & $get $f 'stutters_over_100ms_per_min'
        pipeline_waits         = & $get $l 'pipeline_waits'
        emergency_reclaims     = & $get $l 'emergency_memory_reclaims'
        textures_refused       = & $get $l 'textures_refused_no_room'
    }
    foreach ($key in @($row.Keys)) { $row[$key] = Protect-LabCsvText $row[$key] }
    return [pscustomobject]$row
}
