# Installation

> [!IMPORTANT]
> Use only a copy of the game that **you obtained legally**. This project does not provide, link to, or help obtain games, console dumps, executables, keys, firmware or any copyrighted game file. You set the path to your own files yourself.

## Requirements

| Item | Needed |
|---|---|
| OS | Windows 11, 64-bit (Windows 10 may work but is not the target) |
| GPU | An AMD Radeon card. RX 6000 (RDNA2), RX 7000 (RDNA3) and RX 9000 (RDNA4) are the families compared. |
| Driver | A current AMD Software: Adrenalin Edition driver |
| PowerShell | Windows PowerShell 5.1 (built into Windows 11) or PowerShell 7 |
| VIctory | Your own build or release of [VIctory AMD](https://github.com/eikkapine/victory-amd), set up as its own documentation explains |
| Game | Your own, legally obtained copy |

Nothing else: no Python, no .NET SDK, no compiler.

## 1. Get the Lab

```powershell
git clone https://github.com/Triplex78654/victory-amd-community-lab
cd victory-amd-community-lab
```

Or download the ZIP from GitHub and extract it. Windows may mark downloaded scripts as blocked; unblock them once:

```powershell
Get-ChildItem -Recurse -Filter *.ps1 | Unblock-File
```

## 2. Check the tools

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-Lab.ps1
powershell -ExecutionPolicy Bypass -File tools\Get-AmdHardware.ps1
```

`Test-Lab.ps1` must end with `0 failed`. `-ExecutionPolicy Bypass` applies to that one command only; it does not change your system settings.

If `Get-AmdHardware.ps1` shows `not available` for a value, the Lab could not read it on your PC. That is fine: reports will say so instead of guessing.

## 3. Make VIctory write its measurement files

VIctory writes the files the Lab reads when these environment variables are set before it starts:

| Variable | Value | What VIctory writes |
|---|---|---|
| `VICTORY_FRAME_TIMES_FILE` | a `.csv` path | one line per frame: `elapsed_s,dt_ms,draws` (required) |
| `VICTORY_LOG_FILE` | a `.log` path | the run log (recommended: shaders, pipelines, VRAM and memory counters) |
| `VICTORY_LOG` | `info` | log level the counters need |

The launcher that ships with VIctory (`release\VIctory.ps1`) already sets all three and writes `logs\frames-<time>.csv`, `logs\run-<time>.log` and `logs\settings-<time>.txt` for every session. If you use it, you have nothing to set.

## 4. Uninstall

Delete the folder. The Lab writes nothing outside it (reports go to `out\` unless you choose another folder).
