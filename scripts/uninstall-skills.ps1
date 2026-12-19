[CmdletBinding()]
param(
    [string]$TargetDir = (Join-Path $env:USERPROFILE ".agents\skills"),
    [switch]$DryRun,
    [switch]$Force
)

$ErrorActionPreference = "Stop"

# Resolve repo root relative to this script (scripts/ -> repo root)
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$SkillsRoot = Join-Path $RepoRoot "skills"

if (-not (Test-Path -LiteralPath $SkillsRoot -PathType Container)) {
    throw "Repo skills directory not found: $SkillsRoot"
}

if (-not (Test-Path -LiteralPath $TargetDir -PathType Container)) {
    Write-Host "Target directory does not exist, nothing to uninstall: $TargetDir" -ForegroundColor Yellow
    exit 0
}

$ResolvedTarget = (Resolve-Path -LiteralPath $TargetDir).Path.TrimEnd('\', '/')

# Dynamically collect skill directory names that contain SKILL.md in this repo
$RepoSkillNames = Get-ChildItem -LiteralPath $SkillsRoot -Recurse -Filter "SKILL.md" -File |
    ForEach-Object { $_.Directory.Name } |
    Sort-Object -Unique

if (-not $RepoSkillNames -or $RepoSkillNames.Count -eq 0) {
    throw "No SKILL.md files found under: $SkillsRoot"
}

# Only match direct child directories of TargetDir whose names are in RepoSkillNames
$ToRemove = Get-ChildItem -LiteralPath $ResolvedTarget -Directory |
    Where-Object { $RepoSkillNames -contains $_.Name } |
    Sort-Object Name

$ToKeepCount = (Get-ChildItem -LiteralPath $ResolvedTarget -Directory).Count - $ToRemove.Count

if ($ToRemove.Count -eq 0) {
    Write-Host "No matching skills from this repo found in: $ResolvedTarget" -ForegroundColor Green
    exit 0
}

Write-Host "Source repo : $SkillsRoot ($($RepoSkillNames.Count) skills defined)" -ForegroundColor Cyan
Write-Host "Target dir  : $ResolvedTarget" -ForegroundColor Cyan
Write-Host "Will remove : $($ToRemove.Count) skill(s)" -ForegroundColor Yellow
Write-Host "Will keep   : $ToKeepCount unrelated skill(s)" -ForegroundColor Green
Write-Host ""

foreach ($dir in $ToRemove) {
    Write-Host "  - $($dir.Name)"
}
Write-Host ""

if ($DryRun) {
    Write-Host "[DryRun] No files were deleted." -ForegroundColor Cyan
    exit 0
}

if (-not $Force) {
    $answer = Read-Host "Proceed to remove these $($ToRemove.Count) skill folder(s)? [y/N]"
    if ($answer -notin @("y", "Y", "yes", "YES")) {
        Write-Host "Cancelled. No files were deleted." -ForegroundColor Yellow
        exit 0
    }
}

$RemovedCount = 0
foreach ($dir in $ToRemove) {
    $fullPath = $dir.FullName
    $parentPath = (Split-Path -Parent $fullPath).TrimEnd('\', '/')

    # Safety guard: ensure we only ever delete a direct child of TargetDir
    if ($parentPath -ne $ResolvedTarget) {
        throw "Safety check failed! Unexpected path outside target dir: $fullPath"
    }

    if ($dir.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
        # Remove junction/symlink itself without recursing into its target
        [System.IO.Directory]::Delete($fullPath)
    } else {
        Remove-Item -LiteralPath $fullPath -Recurse -Force
    }
    $RemovedCount++
    Write-Host "Removed: $($dir.Name)" -ForegroundColor Gray
}

Write-Host ""
Write-Host "Done. Removed $RemovedCount skill(s) from $ResolvedTarget." -ForegroundColor Green
