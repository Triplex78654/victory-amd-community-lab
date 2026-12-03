# VIctory AMD Community Lab

Measure, compare and share how [VIctory AMD](https://github.com/eikkapine/victory-amd) runs on **AMD Radeon** graphics cards under **Windows 11**, with reports anyone can reproduce and check.

> [!IMPORTANT]
> **Legal rule: your own, legally obtained copy only.** Every test that involves a game must use a copy of the game that **you obtained legally** and that **you point the tools to yourself**. This project never distributes, and will never accept, games, console dumps, game executables, keys, firmware, copyrighted game files, or anything leaked or pirated. Pull requests that contain such files are closed and deleted.

## What it is

- **Not** VIctory itself and not a fork of it: an independent toolbox that reads the text files VIctory already writes (frame-times CSV, run log, launcher settings) and turns them into reports.
- **Not** affiliated with AMD, Microsoft, the VIctory authors, or any game publisher.
- Community results are **declarative and not certified**: each one is one person's measurement on one PC.

## What you get

| Tool | What it does |
|---|---|
| `tools/Get-AmdHardware.ps1` | Detects your AMD GPU (model, RDNA generation, VRAM, Adrenalin driver), CPU, cores/threads, RAM and Windows version. |
| `tools/Measure-VictoryRun.ps1` | Turns one VIctory session into a **JSON + CSV + Markdown** report: average / minimum FPS, 1% and 0.1% lows, average frame time, p50/p95/p99, stutter counts, shader and pipeline counters, VRAM and memory-pressure counters. Shows you the report and writes it only after you say yes. |
| `tools/Compare-Reports.ps1` | Builds the comparison tables in [RESULTS.md](RESULTS.md) from every report in `reports/`, grouped as RX 9000 / RX 7000 / RX 6000. |
| `tools/Test-Lab.ps1` | Self-test of all of the above on invented sample files, plus a scan for files that must never be published. |

The tools are plain Windows PowerShell scripts: nothing to install or compile, nothing runs in the background, nothing is uploaded, and no game is ever started by them.

## Quick start

```powershell
git clone https://github.com/Triplex78654/victory-amd-community-lab
cd victory-amd-community-lab
powershell -ExecutionPolicy Bypass -File tools\Test-Lab.ps1        # check the tools work on your PC
powershell -ExecutionPolicy Bypass -File tools\Get-AmdHardware.ps1 # see what is detected
```

The current `victory-amd` main source does not write the frame-times CSV expected by `Measure-VictoryRun.ps1`. The Phase 1 procedure captures frame times with PresentMon/CapFrameX, but this reporter does not import those formats yet. Use `Get-AmdHardware.ps1` to inspect the PC; do not treat a report from another or assumed CSV as a VIctory benchmark. See [INSTALLATION.md](INSTALLATION.md), [TESTING.md](TESTING.md) and [BENCHMARKS.md](BENCHMARKS.md) for the current limits.

## Privacy

Reports never contain your Windows user name, computer name, e-mail address or any folder path: path-like settings are dropped and every text is filtered. If anything personal is still found, **nothing is written**. You always see the full report before it is saved, and sharing it is a pull request **you** open. CSV text fields that begin with spreadsheet formula characters are prefixed with an apostrophe. Details: [CONTRIBUTING.md](CONTRIBUTING.md#privacy).

## Honest numbers

- A value the tools cannot find is written as **not available**, never guessed.
- The frame-times CSV holds VIctory's own frames. **Frames added by frame generation are not in it**, so displayed FPS with FG is not measured here (use [PresentMon](https://github.com/GameTechDev/PresentMon) for that). Native and FG results are always reported separately.
- One reference PC (RX 6750 XT, Ryzen 7 5800X, 32 GB) is used to start the project. **It does not represent every AMD card.**

## Documentation

| File | Content |
|---|---|
| [INSTALLATION.md](INSTALLATION.md) | Requirements, setup, enabling VIctory's measurement files |
| [TESTING.md](TESTING.md) | How to run a test and make a report, self-test of the tools |
| [BENCHMARKS.md](BENCHMARKS.md) | The reproducible protocol, metric definitions, known limits |
| [RESULTS.md](RESULTS.md) | Community results and the reference machine |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Sharing a report, privacy, rules for code changes |

## En bref (français)

Boîte à outils indépendante pour mesurer et comparer VIctory sur cartes AMD Radeon (Windows 11). Elle lit les fichiers que VIctory écrit déjà et produit des rapports JSON, CSV et Markdown. **Uniquement avec votre propre copie du jeu, obtenue légalement.** Rien n'est envoyé automatiquement, aucun chemin ni nom d'utilisateur n'est exporté, et les résultats communautaires sont déclaratifs et non certifiés.

## License

Tools and documentation: [MIT](LICENSE). Community reports in `reports/`: [CC BY 4.0](NOTICE). See [NOTICE](NOTICE) for trademarks and third-party software.
