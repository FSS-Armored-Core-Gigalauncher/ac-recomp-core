# Giga Launcher <-> Game Integration Contract (v1)

## 1. Zero-API Static Release Feeds
- Launcher never calls `api.github.com` (avoids 60 req/hr/IP unauthenticated rate limits).
- Per-game manifest URL:
  `https://github.com/FSS-Armored-Core-Gigalauncher/<game-repo>/releases/latest/download/manifest.json`
- Central catalog (`index.json` served via GitHub Pages on `AC-Launcher`) lists enabled game IDs and feed URLs.
- Manifests are signed offline (`ed25519` / `minisign`) with the public key embedded in `ac-launcher`.

## 2. Manifest v1 Schema
```json
{
  "schema": 1,
  "gameId": "acvd",
  "displayName": "Armored Core: Verdict Day",
  "version": "0.1.0",
  "channel": "stable",
  "build": { "gameSha": "", "coreSha": "", "rexglueSha": "", "cinderAbi": 1, "builtAt": "" },
  "launcherApi": 1,
  "entry": { "exe": "acvd.exe", "args": ["--game_data_root={gameDataDir}"] },
  "package": { "url": "...", "sha256": "...", "size": 0 },
  "validate": { "titleId": "0x4E4D0864", "acceptedXex": [] },
  "configSchemaVersion": 1
}
```

## 3. Standard Game Executable CLI Verbs
| Verb | Purpose |
|---|---|
| `--version-json` | Prints embedded `gameSha`, `coreSha`, `rexglueSha`, `cinderAbi`, `dirty`. |
| `--dump-settings-schema` | Emits JSON schema for dynamic settings tab rendering (`core.*` + `game.*`). |
| `--migrate-config` | Runs game-owned config migrations without launcher schema coupling. |
| `--cache-status` | Reports `valid` / `stale` / `missing` + shader cache key. |
| `--precompile-shaders --progress-pipe <name>` | Drives launcher precompile progress dialog. |

## 4. Process & DLL Isolation
- Every game executable acquires `Local\ACRecomp.GameSession` (`ac_core::GameSessionGuard`) at startup so two recomp EXEs never contend for the GPU.
- Every install dir carries its own `D3D12\`, `streamline\`, `fidelityfx\`, and `xess\` DLLs and calls `ac_core::GameSessionGuard::LockDllSearchOrder()`.
- Side-by-side versioned installs under `%LOCALAPPDATA%\ACRecomp\games\<id>\<version>\` with `%APPDATA%\ACRecomp\<id>\` for saves & user configs.
