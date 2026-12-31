param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("rexglue")]
    [string]$Target,

    [string]$RepoPath = "D:\AC-Recomp\rexglue-sdk"
)

$ErrorActionPreference = "Stop"

$dirty = (git -C $RepoPath status -s --ignore-submodules=all | Measure-Object).Count
if ($dirty -gt 0) {
    throw "Refusing to pin: $RepoPath has $dirty uncommitted changes. Commit and push first."
}
$sha = (git -C $RepoPath rev-parse HEAD).Trim()
$cmake = Join-Path $PSScriptRoot "..\CMakeLists.txt"
$content = Get-Content $cmake -Raw
$updated = [regex]::Replace($content, 'set\(AC_CORE_REXGLUE_GIT_TAG "[^"]+"', "set(AC_CORE_REXGLUE_GIT_TAG `"$sha`"")
Set-Content -Path $cmake -Value $updated -NoNewline
Write-Host "Pinned AC_CORE_REXGLUE_GIT_TAG to $sha in $cmake" -ForegroundColor Green
