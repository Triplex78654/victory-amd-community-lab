# Phase 1 — RX 6750 XT baseline capture

This phase measures the current build without changing engine code or tuning settings. It produces two distinct captures: an unprofiled performance run and a profiled diagnostic run. Do not compare their FPS as if the instrumentation were free.

## Important findings from the current source

- `crates/victory-gpu/src/phase2_prof.rs` already exposes `VICTORY_PHASE2_PROFILE=1`. It emits `PHASE2_PACING_STREAM`, `PHASE2_SYS`, hitch snapshots, phase timers, lock waits, D3D12/PSO counters and GPU timestamp-query summaries.
- `VICTORY_TIMER_LOG=1` adds a five-second summary of frame-begin timing.
- The current `main` source does **not** contain the `VICTORY_FRAME_TIMES_FILE` writer described by the existing Lab `BENCHMARKS.md` / `Measure-VictoryRun.ps1` path. The current `frame.rs` tracks frame pacing but does not write that CSV. Therefore, do not assume a `frames-*.csv` file will appear, and do not feed a guessed file to `Measure-VictoryRun.ps1`. Capture actual presented frames with PresentMon/CapFrameX until the engine CSV path is verified or implemented.
- The installer-generated `Play (BEST ...).cmd` currently sets `VICTORY_FRAME_INTERVAL_MS=33.333` and `VICTORY_FPS_CAP=30`. That is a 30 FPS-capped configuration. It is not a valid test of uncapped throughput or 60 FPS headroom.
- `scripts/play.ps1` defaults to the `diag` build and does not set that 30 FPS cap. It is the reproducible entry point for the captures below.

## Test machine

Record these values with every capture:

- CPU: Ryzen 7 5800X
- GPU: Radeon RX 6750 XT 12 GB
- RAM: 32 GB
- Windows build, AMD Adrenalin driver, GPU driver version
- Engine commit SHA and build type (`diag`)
- Game build/version, display resolution, in-game render resolution, quality preset
- Upscaler and mode; frame generation must be OFF for native-FPS measurements
- Console profile, VSync state, display refresh rate, Windows power mode
- Other overlays/recorders running (ideally none)

Use `tools/Get-AmdHardware.ps1 -Json` from this repository to capture the hardware fields the Lab can read. Do not commit raw logs, game files, saves, screenshots containing personal information, or absolute paths.

## Controlled route

1. Use the same save, starting position, route and movement for every run.
2. Warm shaders first, then perform one unmeasured route to warm runtime caches.
3. Capture at least three measured runs of five minutes each for the unprofiled mode.
4. Capture one or two additional five-minute runs with deep profiling enabled.
5. Keep resolution, quality, upscaler, console profile and all other settings identical.
6. Restart the game between runs. Keep the PC plugged in, close downloads/browser/video capture and allow temperatures to stabilize.
7. Do not change memory budgets, worker counts, shader caches or graphics settings during Phase 1.

## Capture modes

Run the helper from the Community Lab folder. It starts the existing engine `scripts/play.ps1` and writes Victory's own log under `out/phase1-*.log`. The game executable is never copied or modified.

### A. Unprofiled throughput (three runs)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Start-Phase1Capture.ps1 `
  -EngineRepo "C:\path\to\victory-amd" `
  -GameExe "C:\path\to\game_scarlett_master.exe" `
  -Mode Throughput
```

This sets `VICTORY_FRAME_INTERVAL_MS=0` (no Victory frame wait) and `VICTORY_LOG=info`. The deep profiler and timer logger remain OFF for the primary throughput measurement. The source documents zero as no wait. It is the throughput/headroom test, not the normal 30 FPS-capped launcher mode.

### B. Deep diagnostic capture (one or two runs)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Start-Phase1Capture.ps1 `
  -EngineRepo "C:\path\to\victory-amd" `
  -GameExe "C:\path\to\game_scarlett_master.exe" `
  -Mode Profiled
```

This adds `VICTORY_PHASE2_PROFILE=1` and `VICTORY_TIMER_LOG=1`. It samples thread CPU, process memory/commit/page faults/I/O, DXGI local/shared VRAM, GPU timestamp work/cadence, phase timers, PSO activity and lock waits. The background OS sampler runs every five seconds. Deep profiling can add overhead; its run is diagnostic, not the primary FPS result.

### C. Optional installed-launcher reference

If you want to document the exact installed launcher behaviour, capture it separately as `Locked30`. It sets the same 33.333 ms interval and 30 FPS cap used by the installer-generated launcher. Do not compare this result with the uncapped result without clearly labelling the cap.

## Frame capture (required for FPS statistics)

Use PresentMon or CapFrameX for each run, targeting the actual `victory.exe`/game presentation process as appropriate. Export the raw CSV and keep it local. Record:
- displayed/presented frame time (ms);
- CPU frame time / CPU busy, where available;
- GPU busy time and GPU latency, where available;
- dropped presents and display mode;
- capture start/end timestamps and process name.

Frame generation stays OFF. If testing it later, make a separate report: generated frames must not be mixed with native FPS.

## What to return for analysis

For each run, provide:
1. the matching `phase1-*.log` Victory log;
2. the PresentMon/CapFrameX CSV;
3. output of `tools/Get-AmdHardware.ps1 -Json`;
4. the exact engine commit SHA;
5. the route description and settings listed above.

Before sharing, inspect logs for usernames, absolute paths, account names and other personal data. Share only logs/CSVs and settings metadata; never share game files or copyrighted assets.

## Acceptance criteria for Phase 1

Phase 1 is complete only when we have:
- three comparable unprofiled runs with native frame-time distributions;
- at least one profiled run from the exact same engine commit and scenario;
- a measured estimate of profiler overhead (profiled vs unprofiled);
- CPU/GPU/VRAM/RAM/commit observations aligned to the same time window;
- confirmed cap state (uncapped vs 30 FPS);
- no unexplained difference in resolution, quality, cache state or frame generation.

No optimization should be selected from a single run. Use the median of the three unprofiled runs and retain each raw run for inspection.
