# devsys sync: upgrades every devsys project to the current plugin version (safe, additive; see upgrade-project.ps1).
# Finds projects in the registry (~/.claude/devsys/projects.json, filled by init and by this script) and by scanning roots
# (default: the folder that contains the devsys source repo, one level deep).
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File sync-projects.ps1 [-Root <dir>[,<dir>]] [-DryRun] [-NoCommit]
param([string[]]$Root = @(), [switch]$DryRun, [switch]$NoCommit)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$version = (Get-Content -Raw -Encoding UTF8 (Join-Path $repo '.claude-plugin\plugin.json') | ConvertFrom-Json).version
$stateDir = Join-Path $env:USERPROFILE '.claude\devsys'
$regPath = Join-Path $stateDir 'projects.json'
if (-not $Root -or $Root.Count -eq 0) { $Root = @(Split-Path $repo -Parent) }

$found = New-Object System.Collections.Generic.List[string]
if (Test-Path $regPath) { try { foreach ($p in ((Get-Content -Raw -Encoding UTF8 $regPath | ConvertFrom-Json).projects)) { if (Test-Path $p) { $found.Add([string]$p) } } } catch {} }
foreach ($r in $Root) {
    Get-ChildItem $r -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.FullName -eq $repo) { return }
        if ((Test-Path (Join-Path $_.FullName 'devsys.json')) -or (Test-Path (Join-Path $_.FullName '.claude\devsys.json'))) { $found.Add($_.FullName) }
    }
}
$projects = @($found | ForEach-Object { (Resolve-Path $_).Path } | Sort-Object -Unique)

$results = @()
foreach ($p in $projects) {
    $args2 = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'upgrade-project.ps1'), '-Target', $p)
    if ($DryRun) { $args2 += '-DryRun' } elseif (-not $NoCommit) { $args2 += '-Commit' }
    $out = & powershell.exe @args2 2>&1 | Out-String
    try { $r = $out | ConvertFrom-Json; $results += $r; "{0,-34} {1} -> {2}  changes={3} skipped={4} {5}" -f (Split-Path $p -Leaf), $r.from, $r.to, @($r.changes).Count, @($r.skipped).Count, $(if ($r.commit) { "commit " + $r.commit } else { '' }) ; @($r.skipped) | ForEach-Object { "    skipped: $_" } }
    catch { "{0,-34} FAILED: {1}" -f (Split-Path $p -Leaf), ($out.Trim() -split "`n" | Select-Object -Last 2) -join ' ' }
}
if (-not $DryRun) {
    if (-not (Test-Path $stateDir)) { New-Item -ItemType Directory -Force $stateDir | Out-Null }
    $json = [ordered]@{ updated = (Get-Date -Format 'yyyy-MM-dd'); devsysVersion = $version; projects = $projects } | ConvertTo-Json -Depth 3
    [IO.File]::WriteAllText($regPath, $json, (New-Object Text.UTF8Encoding($false)))
}
"synced $($projects.Count) project(s) to devsys $version" + $(if ($DryRun) { ' (dry run, nothing changed)' } else { '' })
