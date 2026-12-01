# Contributing

> [!IMPORTANT]
> **Legal rule.** Contributions must never contain games, console dumps, game executables, keys, firmware, copyrighted game files (textures, shaders, audio, video, saves with game assets), or anything leaked or pirated. Tests use only copies of the game that the contributor **obtained legally**. Pull requests that break this rule are closed and their files deleted.

## Share a report

1. Follow the protocol in [BENCHMARKS.md](BENCHMARKS.md).
2. Make the report with `tools\Measure-VictoryRun.ps1` (see [TESTING.md](TESTING.md)) and **read it**.
3. Copy the `.json` and `.md` into `reports/<family>/`, where `<family>` is `rx-9000`, `rx-7000`, `rx-6000` or `other`.
4. Run `tools\Compare-Reports.ps1` (updates `RESULTS.md`) and `tools\Test-Lab.ps1` (must end with `0 failed`).
5. Open a pull request and fill in its checklist.

Do **not** edit the numbers in a report by hand. If something is wrong, fix the input or the tool and make the report again.

Results are published as **declarative, not certified**. By contributing a report you agree to publish it under [CC BY 4.0](NOTICE).

## Privacy

The tools never collect your Windows user name, computer name, e-mail address, folder paths, serial numbers or account IDs:

- settings whose value looks like a path are dropped (only their names are kept);
- every free text (label, scenario, notes, adapter name) is filtered;
- if anything personal is still found, nothing is written;
- you see the full report before it is saved;
- nothing is uploaded, ever. Sharing is a pull request you open yourself.

Still, **read your report before you share it**. Do not attach raw logs, crash dumps or screenshots to issues or pull requests: they can contain paths and names.

## Change the tools

- Keep them dependency-free Windows PowerShell 5.1 scripts, compatible with PowerShell 7.
- Never make a tool guess a value: unknown is `$null` and listed as not available.
- Never add code that uploads, starts a game or VIctory, or reads outside the files the user passes.
- Add a check to `tools\Test-Lab.ps1` for any new parsing or statistic. Sample inputs go in `tests\fixtures\` and must be invented, never taken from a real session.
- Do not copy code from VIctory (GPL-3.0) into this repository: this one is MIT. Reading VIctory's output formats is fine.
- Do not add third-party DLLs or binaries.

## Report a problem

Open an issue with your Windows version, PowerShell version (`$PSVersionTable.PSVersion`), the command you ran and the error text. Remove any path or name from the error before posting.
