# devsys project upgrade: brings a devsys project up to the current plugin's templates, safely.
#  - adds template files the project is missing (never overwrites existing files)
#  - replaces only the devsys-managed CLAUDE.md sections ("How we work (devsys)", "Ownership", "Architecture guardian")
#  - adds missing top-level devsys.json keys and bumps devsysVersion (textual edit, formatting kept)
#  - appends missing .gitignore entries
#  - never edits a file that has uncommitted changes; commits only its own changes (with -Commit)
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File upgrade-project.ps1 -Target <dir> [-DryRun] [-Commit]
param([Parameter(Mandatory)] [string]$Target, [switch]$DryRun, [switch]$Commit)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
. (Join-Path $PSScriptRoot 'lib-licenses.ps1')
$tpl = Join-Path $root 'templates\project'
$version = (Get-Content -Raw -Encoding UTF8 (Join-Path $root '.claude-plugin\plugin.json') | ConvertFrom-Json).version
$Target = (Resolve-Path $Target).Path
$utf8 = New-Object Text.UTF8Encoding($false)
$changes = New-Object System.Collections.ArrayList
$skipped = New-Object System.Collections.ArrayList
$touched = New-Object System.Collections.ArrayList

function Invoke-Git { param([Parameter(ValueFromRemainingArguments)] $a)
    $p = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { & git -C $Target @a 2>$null } finally { $ErrorActionPreference = $p } }
$isRepo = (Invoke-Git rev-parse --is-inside-work-tree) -eq 'true'
$dirty = @()
if ($isRepo) { $dirty = @(Invoke-Git status --porcelain | ForEach-Object { $_.Substring(3).Trim('"') -replace '/', '\' }) }
function Test-Dirty([string]$rel) { return ($dirty -contains $rel) }
function Save-File([string]$rel, [string]$text, [string]$why) {
    if (Test-Dirty $rel) { [void]$skipped.Add("$rel (has uncommitted changes)"); return }
    [void]$changes.Add("$rel - $why"); [void]$touched.Add($rel)
    if (-not $DryRun) {
        $p = Join-Path $Target $rel; $d = Split-Path $p -Parent
        if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force $d | Out-Null }
        [IO.File]::WriteAllText($p, $text, $utf8)
    }
}
function Read-Text([string]$p) { $t = [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8); return $t.TrimStart([char]0xFEFF) }

# --- config -------------------------------------------------------------------
$cfgRel = 'devsys.json'
if (-not (Test-Path (Join-Path $Target $cfgRel))) {
    if (Test-Path (Join-Path $Target '.claude\devsys.json')) {
        Save-File $cfgRel (Read-Text (Join-Path $Target '.claude\devsys.json')) 'moved from .claude\devsys.json (Claude Code protects .claude/)'
    } else { throw "Not a devsys project (no devsys.json): $Target" }
}
$cfgText = if ($DryRun -and -not (Test-Path (Join-Path $Target $cfgRel))) { Read-Text (Join-Path $Target '.claude\devsys.json') } else { Read-Text (Join-Path $Target $cfgRel) }
$cfg = $cfgText | ConvertFrom-Json
$fromVersion = [string]$cfg.devsysVersion

# --- values for placeholders ---------------------------------------------------
$owner = $null
$cfgPath = Join-Path $env:USERPROFILE '.claude\devsys\config.json'
if (Test-Path $cfgPath) { try { $owner = (Get-Content -Raw -Encoding UTF8 $cfgPath | ConvertFrom-Json).owner } catch {} }
$ownerName = if ($owner) { ([string]$owner.firstName + ' ' + [string]$owner.lastName).Trim() } else { [string](Invoke-Git config user.name) }
$ownerNick = if ($owner -and $owner.nickname) { [string]$owner.nickname } else { $ownerName }
$claudeMd = Join-Path $Target 'CLAUDE.md'
$md = if (Test-Path $claudeMd) { Read-Text $claudeMd } else { '' }
$name = Split-Path $Target -Leaf
if ($md -match '(?m)^# (.+)$') { $name = $Matches[1].Trim() }
$purpose = ''
if ($md -match '(?ms)^# .+?\r?\n\s*\r?\n([^#\r\n][^\r\n]*)') { $purpose = $Matches[1].Trim() }
$started = Get-Date -Format 'yyyy-MM-dd'
if ($isRepo) { $first = Invoke-Git log --reverse --format=%ad --date=short | Select-Object -First 1; if ($first) { $started = $first } }
$today = Get-Date -Format 'yyyy-MM-dd'
$map = [ordered]@{
    '{{PROJECT_NAME}}' = $name; '{{ONE_LINE_PURPOSE}}' = $purpose; '{{OWNER_NAME}}' = $ownerName; '{{OWNER_NICK}}' = $ownerNick
    '{{YEAR}}' = $started.Substring(0, 4); '{{DEVSYS_VERSION}}' = $version; '{{DATE}}' = $started; '{{STACK}}' = [string]$cfg.stack
}
function Expand-Template([string]$t) { foreach ($k in $map.Keys) { $t = $t.Replace($k, [string]$map[$k]) }; return $t }

# --- 1. missing template files --------------------------------------------------
$vendored = @(Get-VendoredComponents $Target)
$copyleft = @($vendored | Where-Object { Test-CopyleftLicense $_.license })
$hasLicense = @('LICENSE', 'LICENSE.md', 'LICENSE.txt', 'COPYING') | Where-Object { Test-Path (Join-Path $Target $_) }
Get-ChildItem $tpl -Recurse -File -Force | ForEach-Object {
    $rel = $_.FullName.Substring($tpl.Length).TrimStart('\')
    if (Test-Path (Join-Path $Target $rel)) { return }
    if ($rel -in @('devsys.json', 'CLAUDE.md')) { return }   # handled below
    if ($rel -like 'docs\*' -and $rel -notlike 'docs\ownership\*') { return }   # project docs belong to the project
    if ($rel -eq 'LICENSE') {
        if ($hasLicense) { return }
        if ($copyleft.Count) { [void]$skipped.Add("LICENSE (copyleft code vendored: $(($copyleft | ForEach-Object { $_.name + ' ' + $_.license }) -join ', '); decide the license with the owner)"); return }
    }
    $text = Expand-Template (Read-Text $_.FullName)
    if ($rel -eq 'docs\ownership\human-log.md') {
        $text = ($text -split "`n" | Where-Object { $_ -notmatch '^\d{4}-\d\d-\d\d \| requirement \| Started ' }) -join "`n"
        $text = $text.TrimEnd() + "`n$today | note | Ownership tracking added by devsys $version upgrade. Earlier owner decisions can be back-filled from evidence with /devsys:ownership setup.`n"
    }
    if ($rel -eq 'AI_DISCLOSURE.md') { $text = $text -replace '\*\*Last updated:\*\* [0-9-]+', "**Last updated:** $today" }
    Save-File $rel $text 'added from template'
}

# --- 2. CLAUDE.md managed sections ---------------------------------------------
if ($md) {
    $tmd = Expand-Template (Read-Text (Join-Path $tpl 'CLAUDE.md'))
    function Get-Section([string]$text, [string]$hdr) {
        $m = [regex]::Match($text, "(?ms)^$hdr[^\r\n]*\r?\n.*?(?=^## |\z)")
        if ($m.Success) { return $m } else { return $null }
    }
    $new = $md -replace "`r`n", "`n"
    foreach ($h in @('## How we work \(devsys\)', '## Ownership \(owner:', '## Architecture guardian')) {
        $t = Get-Section $tmd $h
        if (-not $t) { continue }
        $block = $t.Value.TrimEnd() + "`n`n"
        $cur = Get-Section $new $h
        if ($cur) {
            if ($cur.Value.TrimEnd() -ne $t.Value.TrimEnd()) { $new = $new.Substring(0, $cur.Index) + $block + $new.Substring($cur.Index + $cur.Length) }
        } else {
            $anchor = Get-Section $new '## Architecture guardian'
            if (-not $anchor) { $anchor = Get-Section $new '## Project-specific rules' }
            if ($anchor) { $new = $new.Substring(0, $anchor.Index) + $block + $new.Substring($anchor.Index) }
            else { $new = $new.TrimEnd() + "`n`n" + $block }
        }
    }
    if ($new.TrimEnd() -ne ($md -replace "`r`n", "`n").TrimEnd() -or $md.Length -ne ($md.TrimStart([char]0xFEFF)).Length) {
        Save-File 'CLAUDE.md' ($new.TrimEnd() + "`n") 'devsys-managed sections updated (your own sections untouched)'
    }
}

# --- 3. devsys.json: missing top-level keys + version ---------------------------
$tcfgText = Read-Text (Join-Path $tpl 'devsys.json')
$tcfg = $tcfgText | ConvertFrom-Json
$newCfg = $cfgText -replace '"devsysVersion"\s*:\s*"[^"]*"', ('"devsysVersion": "' + $version + '"')
function Get-JsonValueText([string]$json, [string]$key) {
    $i = $json.IndexOf('"' + $key + '"'); if ($i -lt 0) { return $null }
    $i = $json.IndexOf(':', $i) + 1
    while ([char]::IsWhiteSpace($json[$i])) { $i++ }
    $start = $i; $depth = 0; $inStr = $false
    for (; $i -lt $json.Length; $i++) {
        $c = $json[$i]
        if ($inStr) { if ($c -eq '\') { $i++ } elseif ($c -eq '"') { $inStr = $false }; continue }
        if ($c -eq '"') { $inStr = $true; if ($depth -eq 0 -and $i -gt $start) { break }; continue }
        if ($c -eq '{' -or $c -eq '[') { $depth++ } elseif ($c -eq '}' -or $c -eq ']') { $depth--; if ($depth -eq 0) { $i++; break } }
        elseif ($depth -eq 0 -and ($c -eq ',' -or $c -eq "`n")) { break }
    }
    return $json.Substring($start, $i - $start).Trim()
}
$added = @()
foreach ($k in $tcfg.PSObject.Properties.Name) {
    if ($cfg.PSObject.Properties.Name -contains $k) { continue }
    $val = Get-JsonValueText $tcfgText $k
    $close = $newCfg.LastIndexOf('}')
    $newCfg = $newCfg.Substring(0, $close).TrimEnd() + ",`n  `"$k`": $val`n" + $newCfg.Substring($close)
    $added += $k
}
if ($newCfg -ne $cfgText) {
    try { $null = $newCfg | ConvertFrom-Json } catch { throw "devsys.json merge produced invalid JSON in $Target" }
    $why = "devsysVersion $fromVersion -> $version"; if ($added) { $why += "; added: $($added -join ', ')" }
    Save-File $cfgRel $newCfg $why
}

# --- 4. .gitignore ----------------------------------------------------------------
$gi = Join-Path $Target '.gitignore'
$want = @('.claude/settings.local.json', '.env', '.env.*', '!.env.example', '.obsidian/')
$have = if (Test-Path $gi) { @(Get-Content -Encoding UTF8 $gi) } else { @() }
$add = @($want | Where-Object { $have -notcontains $_ })
if ($add.Count) { Save-File '.gitignore' ((($have + $add) -join "`n") + "`n") "added: $($add -join ' ')" }

# --- 5. commit identity: a repo-local git name that differs from the owner profile is corrected ---------
if ($isRepo -and $owner -and $ownerName) {
    $localName = [string](Invoke-Git config --local user.name)
    $localMail = [string](Invoke-Git config --local user.email)
    if ($localName -and $localName -ne $ownerName) {
        [void]$changes.Add("git config (repo-local) user.name '$localName' -> '$ownerName' (owner profile)")
        if (-not $DryRun) { $null = Invoke-Git config --local user.name $ownerName }
    }
    if ($localMail -and $owner.email -and $localMail -ne [string]$owner.email) {
        [void]$changes.Add("git config (repo-local) user.email -> owner profile email")
        if (-not $DryRun) { $null = Invoke-Git config --local user.email ([string]$owner.email) }
    }
}

# --- 6. commit ------------------------------------------------------------------------
$commitId = ''
if ($Commit -and -not $DryRun -and $isRepo -and $touched.Count) {
    $paths = @($touched | ForEach-Object { $_ -replace '\\', '/' })
    if ((Test-Path (Join-Path $Target '.claude\devsys.json')) -and (Test-Path (Join-Path $Target 'devsys.json')) -and -not (Test-Dirty '.claude\devsys.json')) {
        $null = Invoke-Git rm -q --cached .claude/devsys.json; Remove-Item (Join-Path $Target '.claude\devsys.json'); $paths += '.claude/devsys.json'
    }
    $null = Invoke-Git add -- @paths
    $null = Invoke-Git commit -q -m "chore: devsys upgrade $fromVersion -> $version" -m ("Changes:`n- " + ($changes -join "`n- ")) `
        --trailer "AI-Assisted: devsys upgrade-project.ps1 $version" --trailer "Human-Direction: owner asked to sync all devsys projects with the latest devsys ($today)" -- @paths
    $commitId = [string](Invoke-Git rev-parse --short HEAD)
}

[pscustomobject]@{ project = $Target; from = $fromVersion; to = $version; dryRun = [bool]$DryRun; changes = @($changes); skipped = @($skipped); commit = $commitId } | ConvertTo-Json -Depth 4
