# VIctory AMD Community Lab report: AMD Radeon RX 6750 XT

> **Declarative, not certified.** Measured by a community member on their own PC with their own legally obtained game copy. One PC is not representative of every AMD card.

Created (UTC): 2026-12-01T18:49:47Z | Schema: `victory-amd-lab/1`

## Hardware

| Item | Value |
|---|---|
| GPU | AMD Radeon RX 6750 XT (device 73DF, RDNA2, RX 6000) |
| VRAM (dedicated) | 12272 MB |
| AMD driver | Adrenalin 26.11.2 (Windows driver 32.0.21045.29003) |
| CPU | AMD Ryzen 7 5800X 8-Core Processor (8 cores / 16 threads) |
| RAM | 31.9 GB @ 3200 MT/s |
| Windows | Microsoft Windows 11 Famille 26H2 (build 26300) |

## Test

| Item | Value |
|---|---|
| VIctory version | eikkapine/victory-amd 5d91fde + local uncommitted changes |
| Console profile | Xbox Series S |
| Upscaler | FSR 4.1.2 |
| Frame generation | off |
| Launcher summary | AMD Ryzen 7 5800X 8-Core Processor / 16 threads / 32 GB RAM / AMD Radeon RX 6750 XT RDNA2 12 GB / Medium quality, 1080p Series S, FSR 4, Locked 30 |
| Label | reference free play |
| Scenario | Free play from start, about 17 minutes, no fixed route. Not a controlled benchmark. |
| Shader/pipeline cache | unknown |
| Warm-up skipped | 0 s |

## Frame times (VIctory frames; generated FG frames are not in this CSV)

| Metric | Value |
|---|---|
| Frames counted | 13741 over 1028.7 s (213 idle frames, 0 warm-up frames left out) |
| Average FPS | 13.4 |
| 1% low FPS | 1.1 |
| 0.1% low FPS | 0.3 |
| Minimum FPS | 0.1 |
| Average frame time | 74.9 ms |
| p50 / p95 / p99 | 48.6 / 202.8 / 483.4 ms |
| Worst frame | 16243 ms |
| Frames > 50 / 100 / 250 ms | 6640 / 1868 / 495 |
| Frames > 2x median | 1993 |
| Stutters > 100 ms per minute | 108.95 |

## Engine log counters

| Counter | Value |
|---|---|
| Adapter seen by VIctory | AMD Radeon RX 6750 XT (12242 MB) |
| VRAM budget at start / tier | 11474 MB / 12GB |
| Shaders translated / failed | 3491 / 0 |
| Host pipelines made / refused | 1882 / 0 |
| Waits for a pipeline (count / total ms) | 190 / 63331 |
| Stats reports with draws dropped for want of a pipeline | 161 of 192 |
| Emergency memory reclaims (of which freed nothing) | 525 (382) |
| Texture uploads refused for lack of VRAM room | 18267144 |
| Textures left empty for lack of room | 59082 |
| Textures made without their top levels | 159523 |
| E_OUTOFMEMORY mentions | 0 |
| Log lines info / warn / error | 53124 / 819 / 0 |

## Not available in this report

- displayed FPS with frame generation (the CSV holds VIctory frames only; use PresentMon for displayed frames)
- GPU busy time and shader compile time (VIctory does not log them at info level)

## Notes

First reference report of the Lab, made from one session on the maintainer PC. Single run, no fixed route, cache state not controlled: use it as a starting point, not as a verdict.

