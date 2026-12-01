# Testing

> [!IMPORTANT]
> Test only with a copy of the game that **you obtained legally**. The Lab never starts a game or VIctory: you play, the Lab reads the files afterwards.

## Make a report from one session

1. Play the session with VIctory, following the protocol in [BENCHMARKS.md](BENCHMARKS.md).
2. Close the game.
3. Run, with the files of that session:

```powershell
powershell -ExecutionPolicy Bypass -File tools\Measure-VictoryRun.ps1 `
    -FramesCsv  'C:\path\to\logs\frames-20261201-175326.csv' `
    -Log        'C:\path\to\logs\run-20261201-175326.log' `
    -Settings   'C:\path\to\logs\settings-20261201-175326.txt' `
    -VictoryVersion 'v2026.11.30.7' `
    -Label 'route-a-native' -Scenario 'Route A, 5 min, see BENCHMARKS.md' `
    -CacheState warm -SkipSeconds 30
```

4. Read the preview. Answer `y` to write it, anything else to stop.
5. The report is in `out\` as `<date>-<gpu>-<label>.json`, `.csv` and `.md`.

| Parameter | Meaning |
|---|---|
| `-FramesCsv` | VIctory's frame-times CSV (required) |
| `-Log` | VIctory's run log (optional; without it the engine counters are listed as not available) |
| `-Settings` | the launcher's `settings-<time>.txt` (optional) |
| `-VictoryVersion` | the release tag or commit you ran (required, typed by you) |
| `-Label`, `-Scenario`, `-Notes` | short free text; filtered for personal data |
| `-CacheState` | `warm` (second run after warming shaders), `cold`, or `unknown` |
| `-SkipSeconds` | seconds at the start of the CSV to leave out (loading, menus) |
| `-IncludeIdle` | keep frames with no draws (loading screens); left out by default |
| `-NoHardware` | do not scan this PC (when the run was made on another PC) |
| `-OutDir` | where to write (default `out\`, which git ignores) |

The paths you pass are never written into the report.

## Compare reports

```powershell
powershell -ExecutionPolicy Bypass -File tools\Compare-Reports.ps1 -Csv out\all-results.csv
```

This rewrites the tables in `RESULTS.md` from every `reports\**\*.json`, and optionally writes them as one CSV.

## Self-test of the tools

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-Lab.ps1
```

It checks:

- the statistics on a frame list with known answers;
- the log and settings parsing on invented sample files (`tests\fixtures\`);
- the privacy filter;
- the whole report pipeline and the comparison table;
- that the hardware scan runs;
- that the repository holds no forbidden file type, no file over 1 MB, no personal path, user name or e-mail address.

The same test runs on GitHub for every pull request. It must end with `0 failed`.

## What a passing self-test does not prove

It proves the Lab computes and filters correctly. It says nothing about whether a game runs well, or at all, under VIctory. Only reports with real measurements say that, and only for the PC and settings they describe.
