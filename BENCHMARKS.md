# Benchmark protocol

> [!IMPORTANT]
> Benchmarks use **your own, legally obtained copy** of the game only. Never share game files, saves that contain copyrighted assets, screenshots of protected content beyond what is needed, or raw logs.

The goal is results that someone else can repeat. A number without its conditions is not useful.

For the current RX 6750 XT baseline procedure, see [Phase 1 — RX 6750 XT baseline capture](docs/PHASE1_BASELINE_RX6750XT.md). The procedure uses PresentMon/CapFrameX for frame-time capture and Victory's deep profiler for diagnosis.

## The protocol

1. **Same build.** Note the exact VIctory release tag or commit. Do not compare two different builds as if they were one.
2. **Warm cache.** Let VIctory translate and compile shaders first (its "Warm Shaders" step, or one full session). Then measure the **second** run. Mark it `-CacheState warm`. A first run after an update is `cold` and will stutter more; report it as such if you measure it.
3. **Same route.** Use one save and one route of about 5 minutes that you can repeat: the same start point, the same path, the same speed. Describe it in `-Scenario` without naming copyrighted content beyond what is needed.
4. **Skip loading.** Pass `-SkipSeconds` so the loading screen and menus are not counted. Frames with no draws are already left out.
5. **Three runs.** Measure three runs per setting and share the **median** run, or all three.
6. **Native first, frame generation separate.** Measure with frame generation **off** (native FPS). If you test FG, make a separate report. Never mix the two in one number.
7. **Quiet PC.** Close overlays, recording, browsers and downloads. Note the power plan and whether the PC was cool.
8. **Change one thing at a time** when comparing settings (upscaler, quality, console profile, driver).

## Metric definitions

All values come from VIctory's frame-times CSV (`dt_ms` = time between two of VIctory's frames).

| Metric | Definition |
|---|---|
| Average FPS | 1000 / mean frame time |
| Minimum FPS | 1000 / the slowest frame |
| 1% low FPS | 1000 / mean of the slowest 1% of frames |
| 0.1% low FPS | 1000 / mean of the slowest 0.1% of frames (at least one frame) |
| p50 / p95 / p99 | nearest-rank percentiles of frame time, in ms |
| Frames > 50 / 100 / 250 ms | count of frames slower than each threshold |
| Frames > 2x median | frames at least twice as slow as the median |
| Stutters per minute | frames over 100 ms per minute of counted play |

From the run log (counted lines, not timings):

| Counter | Source line in the VIctory log |
|---|---|
| Shaders translated / failed | `shader translated` / `shader does not translate` |
| Host pipelines made / refused | `host pipeline shaders=` / `host pipeline refused` |
| Pipeline waits | `waited for its host pipeline ... ms=` (count and sum of ms) |
| Draws dropped for want of a pipeline | stats lines with `dropped N without a host pipeline`, N > 0 |
| Emergency memory reclaims | `emergency GPU/commit reclaim finished` (and how many freed nothing) |
| Texture room counters | last `TEX_HEALTH` line and `textures blurry instead of black` line |
| VRAM budget, upscaler, frame generation | VIctory's start-up lines |

## Known limits

- **Current source / CSV compatibility:** the current `victory-amd` `main` source does not appear to write the `VICTORY_FRAME_TIMES_FILE` CSV consumed by `Measure-VictoryRun.ps1`. Until a writer is verified or added, do not assume the CSV exists. Use PresentMon/CapFrameX for actual presented-frame times; the Lab report script cannot consume that CSV directly yet.
- **Frame generation:** generated frames are not in VIctory's CSV, so displayed FPS with FG is **not measured**. Use [PresentMon](https://github.com/GameTechDev/PresentMon) and report it separately.
- **GPU busy time and shader compile time** are not in VIctory's info-level log, so they are listed as not available.
- **"Shaders translated"** counts every translation VIctory logs, including ones served from its disk cache. It is not a cache-miss count.
- **Log formats can change** between VIctory versions. A counter that stays at 0 on a new version may mean the line changed: check before drawing conclusions, and open an issue.
- **Hardware** is read when the report is made. Use `-NoHardware` for a run made on another PC.
- **One PC is one data point.** Compare cards only between reports with the same VIctory build and the same settings.
