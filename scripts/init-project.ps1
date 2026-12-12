# devsys: scaffold a project from templates/project. Never overwrites existing files.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File init-project.ps1 -Target <dir> -Name <name> [-Purpose ..] [-Stack ..]
#        [-Build ..] [-Test ..] [-Check ..] [-Run ..] [-Format ..] [-HighRisk]
param(
    [Parameter(Mandatory)] [string]$Target,
    [Parameter(Mandatory)] [string]$Name,
    [string]$Purpose = '{{ONE_LINE_PURPOSE}}',
    [string]$Stack = '{{STACK}}',
    [string]$Build = '{{BUILD_CMD}}',
    [string]$Test = '{{TEST_CMD}}',
    [string]$Check = '{{CHECK_CMD}}',
    [string]$Run = '{{RUN_CMD}}',
    [string]$Format = '{{FORMAT_CMD}}',
    [switch]$HighRisk,
    [string]$OwnerName = '',
    [string]$OwnerNick = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$src = Join-Path $root 'templates\project'
$version = (Get-Content -Raw -Encoding UTF8 (Join-Path $root '.claude-plugin\plugin.json') | ConvertFrom-Json).version
if (-not (Test-Path $Target)) { New-Item -ItemType Directory -Force $Target | Out-Null }
$Target = (Resolve-Path $Target).Path

# Owner (authorship): parameters, else the devsys owner profile, else git config
$profileOwner = $null
$cfgPath = Join-Path $env:USERPROFILE '.claude\devsys\config.json'
if (Test-Path $cfgPath) { try { $profileOwner = (Get-Content -Raw -Encoding UTF8 $cfgPath | ConvertFrom-Json).owner } catch {} }
if (-not $OwnerName -and $profileOwner) { $OwnerName = ([string]$profileOwner.firstName + ' ' + [string]$profileOwner.lastName).Trim() }
if (-not $OwnerNick -and $profileOwner) { $OwnerNick = [string]$profileOwner.nickname }
if (-not $OwnerName) { $OwnerName = (& git config --global user.name 2>$null) }
if (-not $OwnerName) { $OwnerName = '{{OWNER_NAME}}' }
if (-not $OwnerNick) { $OwnerNick = $OwnerName }

# JSON-escape values that go into devsys.json
function ConvertTo-JsonText([string]$s) { return ($s | ConvertTo-Json).Trim('"') }

$map = [ordered]@{
    '{{PROJECT_NAME}}'     = $Name
    '{{ONE_LINE_PURPOSE}}' = $Purpose
    '{{STACK}}'            = $Stack
    '{{BUILD_CMD}}'        = $Build
    '{{TEST_CMD}}'         = $Test
    '{{CHECK_CMD}}'        = $Check
    '{{RUN_CMD}}'          = $Run
    '{{FORMAT_CMD}}'       = $Format
    '{{DATE}}'             = (Get-Date -Format 'yyyy-MM-dd')
    '{{LANE}}'             = 'TBD'
    '{{OWNER_NAME}}'       = $OwnerName
    '{{OWNER_NICK}}'       = $OwnerNick
    '{{YEAR}}'             = (Get-Date -Format 'yyyy')
    '{{DEVSYS_VERSION}}'   = $version
}

$created = @(); $skipped = @()
$utf8 = New-Object System.Text.UTF8Encoding($false)
Get-ChildItem -Path $src -Recurse -File -Force | ForEach-Object {
    $rel = $_.FullName.Substring($src.Length).TrimStart('\')
    $dest = Join-Path $Target $rel
    if (Test-Path $dest) { $skipped += $rel; return }
    $dir = Split-Path $dest -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    $text = [IO.File]::ReadAllText($_.FullName, [Text.Encoding]::UTF8)
    $isJson = $rel -like '*.json'
    foreach ($k in $map.Keys) {
        $v = [string]$map[$k]
        if ($isJson -and $v -notmatch '^\{\{.*\}\}$') { $v = ConvertTo-JsonText $v }
        $text = $text.Replace($k, $v)
    }
    if ($rel -eq 'devsys.json') {
        $text = $text -replace '"devsysVersion": "[^"]*"', ('"devsysVersion": "' + $version + '"')
        if ($HighRisk) { $text = $text.Replace('"highRisk": false', '"highRisk": true') }
    }
    [IO.File]::WriteAllText($dest, $text, $utf8)
    $created += $rel
}

# git repo
$gitNew = $false
Push-Location $Target
$prevEap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'   # PS 5.1 turns native stderr into errors
try {
    $null = & git rev-parse --is-inside-work-tree 2>&1
    if ($LASTEXITCODE -ne 0) { $null = & git init -q -b main 2>&1; $gitNew = $true }
    # Commit identity: if git has none, use the owner profile (repo-local)
    $mail = & git config user.email 2>$null
    if (-not $mail -and $profileOwner -and $profileOwner.email) {
        $null = & git config user.name $OwnerName 2>&1
        $null = & git config user.email ([string]$profileOwner.email) 2>&1
    }
} finally { $ErrorActionPreference = $prevEap; Pop-Location }

# .gitignore entries for local state
$gi = Join-Path $Target '.gitignore'
$want = @('.claude/settings.local.json', '.env', '.env.*', '!.env.example', '.obsidian/')
$have = if (Test-Path $gi) { Get-Content $gi } else { @() }
$add = $want | Where-Object { $have -notcontains $_ }
if ($add) { Add-Content -Path $gi -Value $add -Encoding UTF8 }

# Register the project so /devsys sync can upgrade it later
$reg = Join-Path $env:USERPROFILE '.claude\devsys\projects.json'
$list = @(); if (Test-Path $reg) { try { $list = @((Get-Content -Raw -Encoding UTF8 $reg | ConvertFrom-Json).projects) } catch {} }
if ($list -notcontains $Target) {
    $list += $Target
    if (-not (Test-Path (Split-Path $reg))) { New-Item -ItemType Directory -Force (Split-Path $reg) | Out-Null }
    [IO.File]::WriteAllText($reg, ([ordered]@{ updated = (Get-Date -Format 'yyyy-MM-dd'); projects = $list } | ConvertTo-Json -Depth 3), $utf8)
}

[pscustomobject]@{ target = $Target; owner = "$OwnerName ($OwnerNick)"; created = $created; skipped_existing = $skipped; git_initialized = $gitNew } | ConvertTo-Json -Depth 4
