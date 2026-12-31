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
    [string[]]$AcceptedXex = @()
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

$json = $manifest | ConvertTo-Json -Depth 6
[System.IO.File]::WriteAllText($OutPath, $json + "`n", (New-Object System.Text.UTF8Encoding($false)))
Write-Host "MANIFEST_OK: $OutPath ($GameId v$Version, sha256=$sha256, size=$($zipFile.Length))" -ForegroundColor Green
