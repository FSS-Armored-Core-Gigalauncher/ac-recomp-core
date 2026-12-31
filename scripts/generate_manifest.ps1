param(
    [Parameter(Mandatory = $true)]
    [string]$GameId,

    [Parameter(Mandatory = $true)]
    [string]$DisplayName,

    [Parameter(Mandatory = $true)]
    [string]$Version,

    [Parameter(Mandatory = $true)]
    [string]$ZipPath,

    [Parameter(Mandatory = $true)]
    [string]$DownloadUrl,

    [Parameter(Mandatory = $true)]
    [string]$ExeName,

    [Parameter(Mandatory = $true)]
    [string]$TitleId,

    [string]$Channel = "stable",
    [string]$OutPath = "",
    [string]$GameRepoPath = "",
    [string]$CoreRepoPath = "",
    [string]$RexGlueRepoPath = "D:\AC-Recomp\rexglue-sdk",
    [int]$CinderAbi = 1,
    [int]$ConfigSchemaVersion = 1,
    [string[]]$AcceptedXex = @(),
    [string]$ReleaseNotes = "",
    [string]$SigningKeyPath = "",
    [string]$MinisignKeyPath = ""
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $ZipPath -PathType Leaf)) {
    throw "Release archive not found: $ZipPath"
}

if ([string]::IsNullOrWhiteSpace($CoreRepoPath)) {
    $CoreRepoPath = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
}
if ([string]::IsNullOrWhiteSpace($OutPath)) {
    $OutPath = Join-Path (Split-Path -Parent (Resolve-Path $ZipPath).Path) "manifest.json"
}

function Get-RepoSha([string]$RepoPath) {
    if ([string]::IsNullOrWhiteSpace($RepoPath) -or -not (Test-Path $RepoPath)) {
        return "unknown"
    }
    try {
        $sha = (git -C $RepoPath rev-parse --short=12 HEAD 2>$null)
        if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($sha)) {
            return $sha.Trim()
        }
    } catch {}
    return "unknown"
}

$zipFile = Get-Item (Resolve-Path $ZipPath).Path
$sha256 = (Get-FileHash -Path $zipFile.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
$builtAt = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")

$manifest = [ordered]@{
    schema = 1
    gameId = $GameId
    displayName = $DisplayName
    version = $Version
    channel = $Channel
    build = [ordered]@{
        gameSha = Get-RepoSha $GameRepoPath
        coreSha = Get-RepoSha $CoreRepoPath
        rexglueSha = Get-RepoSha $RexGlueRepoPath
        cinderAbi = $CinderAbi
        builtAt = $builtAt
    }
    launcherApi = 1
    entry = [ordered]@{
        exe = $ExeName
        args = @("--game_data_root={gameDataDir}")
    }
    package = [ordered]@{
        url = $DownloadUrl
        sha256 = $sha256
        size = [int64]$zipFile.Length
    }
    validate = [ordered]@{
        titleId = $TitleId
        acceptedXex = $AcceptedXex
    }
    configSchemaVersion = $ConfigSchemaVersion
}
if (-not [string]::IsNullOrWhiteSpace($ReleaseNotes)) {
    $manifest["releaseNotes"] = $ReleaseNotes
}

$json = $manifest | ConvertTo-Json -Depth 6
[System.IO.File]::WriteAllText($OutPath, $json + "`n", (New-Object System.Text.UTF8Encoding($false)))
Write-Host "MANIFEST_OK: $OutPath ($GameId v$Version, sha256=$sha256, size=$($zipFile.Length))" -ForegroundColor Green

# Optional offline Ed25519 / Minisign signature generation (upload alongside manifest.json).
if (-not [string]::IsNullOrWhiteSpace($MinisignKeyPath)) {
    $minisignCmd = Get-Command minisign -ErrorAction SilentlyContinue
    if (-not $minisignCmd) {
        throw "minisign not found on PATH; cannot sign manifest with $MinisignKeyPath"
    }
    # Pure Ed25519 mode (no -H prehash) matching ac-launcher's RFC 8032 verifier.
    & $minisignCmd.Source -S -s $MinisignKeyPath -m $OutPath -x "$OutPath.minisig"
    if ($LASTEXITCODE -ne 0) {
        throw "minisign failed with exit code $LASTEXITCODE"
    }
    Write-Host "MANIFEST_SIGNED (minisign): $OutPath.minisig" -ForegroundColor Green
}
elseif (-not [string]::IsNullOrWhiteSpace($SigningKeyPath)) {
    if (-not (Test-Path $SigningKeyPath -PathType Leaf)) {
        throw "Ed25519 PEM signing key not found: $SigningKeyPath"
    }
    $opensslCandidates = @(
        (Get-Command openssl -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue),
        "C:\Program Files\Git\usr\bin\openssl.exe"
    ) | Where-Object { $_ -and (Test-Path $_) }
    $opensslExe = $opensslCandidates | Select-Object -First 1
    if (-not $opensslExe) {
        throw "openssl.exe not found; install Git for Windows or OpenSSL 3+ to sign with an Ed25519 PEM key."
    }
    $rawSigPath = "$OutPath.sig.bin"
    & $opensslExe pkeyutl -sign -inkey $SigningKeyPath -rawin -in $OutPath -out $rawSigPath
    if ($LASTEXITCODE -ne 0) {
        throw "openssl Ed25519 signing failed with exit code $LASTEXITCODE"
    }
    $sigBytes = [System.IO.File]::ReadAllBytes($rawSigPath)
    Remove-Item -Force $rawSigPath -ErrorAction SilentlyContinue
    if ($sigBytes.Length -ne 64) {
        throw "Expected 64-byte Ed25519 signature from openssl, got $($sigBytes.Length) bytes."
    }
    $sigHex = ([System.BitConverter]::ToString($sigBytes) -replace "-", "").ToLowerInvariant()
    [System.IO.File]::WriteAllText("$OutPath.sig", $sigHex + "`n", (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "MANIFEST_SIGNED (ed25519): $OutPath.sig" -ForegroundColor Green
}
