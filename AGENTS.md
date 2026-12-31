# AC Recomp Workspace — Cross-Repo Boundary Rules

## Repository Topology (`FSS-Armored-Core-Gigalauncher`)
- `rexglue-sdk` (`fss/0.15`, `D:\AC-Recomp\rexglue-sdk`): Unified ReXGlue v0.15.0 fork (`REXGLUE_ENABLE_ACFA` / `REXGLUE_ENABLE_ACVD`).
  Keep upstream diffs minimal; extract shared rendering subsystems incrementally into `ac-recomp-core`.
- `ac-recomp-core` (`main`, `D:\AC-Recomp\ac-recomp-core`): Shared Cinder `.cnd` effect library, `ac::core` C++ helpers
  (`process_guard.h`, `version_info.h`, build stamps, launcher contract), and workspace automation (`ws.ps1`, `pin-core.ps1`, `generate_manifest.ps1`).
- `AC-Launcher` (`main`, `D:\AC-Recomp\ac-launcher`): Standalone multi-tab Giga Launcher (zero linked game code; communicates via
  signed `manifest.json`, CLI verbs like `--version-json`, and per-game pipes).
- `ACFA-Recomp` (`D:\AC For Answer PC port`) / `ACVD-Recomp` (`D:\AC Verdict Day Recomp`, private until release) —
  future `AC4-Recomp` / `AC5-Recomp`: Game-specific PPC hooks, manifests, map presets, and renderer adapters.

## Quick Reference Commands
```powershell
# 1. Check all 5 local repos at once (branch, SHA, dirty count)
& "D:\AC-Recomp\ac-recomp-core\scripts\ws.ps1"

# 2. Pin a verified unified rexglue-sdk fss/0.15 commit into ac-recomp-core
& "D:\AC-Recomp\ac-recomp-core\scripts\pin-core.ps1" -Target rexglue

# 3. Build standalone Giga Launcher (Release + unit tests)
& "D:\AC-Recomp\ac-launcher\build.ps1" -Config Release

# 4. Build AC:FA or AC:VD against local sibling unified SDK + ac-recomp-core overrides
#    (omit -DREXSDK_DIR to keep using each repo's existing thirdparty/rexglue-sdk)
cmake ... -DREXSDK_DIR="D:/AC-Recomp/rexglue-sdk" -DAC_CORE_DIR="D:/AC-Recomp/ac-recomp-core"

# 5. Generate schema-v1 manifest.json for a release archive
& "D:\AC-Recomp\ac-recomp-core\scripts\generate_manifest.ps1" -GameId acfa -DisplayName "Armored Core: For Answer" -Version 0.1.3 -ZipPath dist\ACFA-Recomp-v0.1.3-win-x64.zip -DownloadUrl "https://github.com/FSS-Armored-Core-Gigalauncher/ACFA-Recomp/releases/download/v0.1.3/ACFA-Recomp-v0.1.3-win-x64.zip" -ExeName acfa.exe -TitleId 0x55530816
```

## Hard Guardrails
1. **No `gen4`/`gen5`/`forward`/`lpp` branching inside shared `cinder/lib/*.cnd` effects.**
   Effects produce raw terms (`AO`, `shadow`, `GI`, `SSR`, `fog`); game adapters composite them.
2. **Never commit `generated/` PPC C++ trees, ISOs, XEXs, or copyrighted assets.**
3. **Never tag `good-*` or cut a release while a local override is active or any repo is dirty.**
4. **Always build BOTH `acfa` and `acvd` against `rexglue-sdk` (`fss/0.15`) before committing SDK edits.**
5. **Pre-migration `.bundle` backups** live in `D:\AC-Recomp-Backups\`.
