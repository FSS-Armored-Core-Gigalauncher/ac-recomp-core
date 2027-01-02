# Workspace Status Dashboard across all AC Recomp repositories
$Repos = @(
    @{ Name = "ac-launcher";    Path = "D:\AC-Recomp\ac-launcher" },
    @{ Name = "ac-recomp-core"; Path = "D:\AC-Recomp\ac-recomp-core" },
    @{ Name = "rexglue-sdk";    Path = "D:\AC-Recomp\rexglue-sdk" },
    @{ Name = "ac4-recomp";     Path = "D:\Armored Core 4 Port" },
    @{ Name = "acfa-recomp";    Path = "D:\AC For Answer PC port" },
    @{ Name = "acvd-recomp";    Path = "D:\AC Verdict Day Recomp" }
)

Write-Host ("{0,-18} {1,-14} {2,-10} {3,-8} {4}" -f "REPO", "BRANCH", "SHA", "DIRTY", "PATH") -ForegroundColor Cyan
Write-Host ("-" * 85)
foreach ($r in $Repos) {
    if (-not (Test-Path (Join-Path $r.Path ".git"))) {
        Write-Host ("{0,-18} {1,-14} {2,-10} {3,-8} {4}" -f $r.Name, "(no git)", "-", "-", $r.Path) -ForegroundColor Yellow
        continue
    }
    $branch = (git -C $r.Path rev-parse --abbrev-ref HEAD 2>$null).Trim()
    $sha = (git -C $r.Path rev-parse --short HEAD 2>$null).Trim()
    $dirty = (git -C $r.Path status -s --ignore-submodules=all 2>$null | Measure-Object).Count
    $color = if ($dirty -gt 0) { "Yellow" } else { "Green" }
    Write-Host ("{0,-18} {1,-14} {2,-10} {3,-8} {4}" -f $r.Name, $branch, $sha, $dirty, $r.Path) -ForegroundColor $color
}
