# AC Recomp Workspace — Cross-Repo Boundary Rules

## Repository Topology (Option 1: GitHub Org + Sibling Overrides)
- `rexglue-sdk` (`fss/0.15`): Unified ReXGlue v0.15.0 fork (`REXGLUE_ENABLE_ACFA` / `REXGLUE_ENABLE_ACVD`).
  Keep upstream diffs minimal; extract shared rendering subsystems incrementally into `ac-recomp-core`.
- `ac-recomp-core`: Shared Cinder `.cnd` effect library, `ac::core` C++ helpers (`process_guard.h`,
  build metadata, launcher contract), and workspace automation (`ws.ps1`, `pin-core.ps1`).
- `ac-launcher`: Standalone multi-tab Giga Launcher (zero linked game code; communicates via
  signed `manifest.json`, CLI verbs, and per-game pipes).
- `acfa-recomp` / `acvd-recomp` (future: `ac4-recomp`, `ac5-recomp`): Game-specific PPC hooks,
  manifests, map presets, and renderer adapters.

## Hard Guardrails
1. **No `gen4`/`gen5`/`forward`/`lpp` branching inside shared `cinder/lib/*.cnd` effects.**
   Effects produce raw terms (`AO`, `shadow`, `GI`, `SSR`, `fog`); game adapters composite them.
2. **Never commit `generated/` PPC C++ trees, ISOs, XEXs, or copyrighted assets.**
3. **Never tag `good-*` or cut a release while a local override is active or any repo is dirty.**
4. **Always build BOTH `acfa` and `acvd` against `rexglue-sdk` (`fss/0.15`) before committing SDK edits.**
