# devsys SessionStart: current task, budget level, update reminder. <= ~10 lines of context.
. "$PSScriptRoot\common.ps1"

$in = Read-HookInput
$proj = Get-ProjectDir $in
if (-not (Test-DevsysProject $proj)) { exit 0 }
$cfg = Get-DevsysConfig $proj
$lines = @()
$userMsg = @()

# Routing: skills don't reliably auto-trigger (eval finding), so state it once per session.
if ($cfg) { $lines += 'devsys project: for any request to build, add, change or fix code, first invoke the Skill tool with skill "devsys:build" (it picks the lane; small changes go to the Quick lane, tests first). Questions and explanations need no skill.' }

# Current task = first unchecked box in docs/plan.md
$plan = Join-Path $proj 'docs\plan.md'
if (Test-Path $plan) {
    $task = Get-Content -Encoding UTF8 $plan | Where-Object { $_ -match '^\s*-\s\[\s\]\s+\S' } | Select-Object -First 1
    if ($task) { $lines += "devsys current task: " + $task.Trim() }
}

# Budget
$lvl = Get-UsageLevel $cfg
if ($lvl) {
    $lines += (Get-BudgetGuidance $lvl.Level) + " (5h " + $lvl.FiveHour + "%, 7d " + $lvl.SevenDay + "%)"
    if ($in -and $in.session_id) { Set-Content -Path (Join-Path (Get-DevsysStateDir) ("level-" + $in.session_id + ".txt")) -Value $lvl.Level -Encoding ASCII }
} else {
    $lines += "devsys budget: unknown (no fresh statusline data). Sonnet for execution, Opus (architect) for planning only, no parallel agents; suggest /usage if work is heavy."
}

# Update reminder (suggest-only), only on fresh startup
if (-not $in -or $in.source -eq 'startup') {
    $lc = Join-Path (Get-DevsysStateDir) 'last-check.txt'
    if (-not (Test-Path $lc)) {
        Set-Content -Path $lc -Value (Get-Date -Format 'yyyy-MM-dd') -Encoding ASCII
    } else {
        try {
            $last = [datetime]::ParseExact((Get-Content -Raw $lc).Trim(), 'yyyy-MM-dd', $null)
            $days = [int][math]::Floor(((Get-Date).Date - $last).TotalDays)
            if ($days -ge 30) {
                $msg = "devsys: last update check was $days days ago. Run /devsys:update? (suggest-only)"
                $userMsg += $msg
                $lines += "$msg Mention this to the user once; do not run it unless they say yes."
            }
        } catch {}
    }
}

# Project made with an older devsys: suggest the safe upgrade (once per session start)
if ($cfg -and $cfg.devsysVersion -and (-not $in -or $in.source -eq 'startup')) {
    try {
        $pj = Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) '.claude-plugin\plugin.json'
        $pv = [string](Get-Content -Raw -Encoding UTF8 $pj | ConvertFrom-Json).version
        if ($pv -and ([version]([string]$cfg.devsysVersion -replace '[^0-9.]', '') -lt [version]$pv)) {
            $msg = "devsys: this project was set up with devsys $($cfg.devsysVersion); installed is $pv. Run /devsys:upgrade? (safe: adds missing files, refreshes devsys sections only)"
            $userMsg += $msg
            $lines += "$msg Mention this to the user once; do not run it unless they say yes."
        }
    } catch {}
}

# Ownership audit reminder (suggest-only, per project), only on fresh startup
if ($cfg -and $cfg.ownership -and (-not $in -or $in.source -eq 'startup')) {
    $every = 90
    if ($cfg.ownership.auditEveryDays) { $every = [int]$cfg.ownership.auditEveryDays }
    $la = Join-Path $proj 'docs\ownership\last-audit.txt'
    $base = $null
    try {
        if (Test-Path $la) { $base = [datetime]::ParseExact((Get-Content -Raw $la).Trim(), 'yyyy-MM-dd', $null) }
        elseif (Test-Path (Join-Path $proj 'docs\ownership\README.md')) { $base = (Get-Item (Join-Path $proj 'docs\ownership\README.md')).LastWriteTime.Date }
    } catch {}
    if ($base) {
        $od = [int][math]::Floor(((Get-Date).Date - $base).TotalDays)
        if ($od -ge $every) {
            $msg = "devsys: ownership audit last done $od days ago. Run /devsys:ownership? (refreshes disclosure, license scan, IP summary)"
            $userMsg += $msg
            $lines += "$msg Mention this to the user once; do not run it unless they say yes."
        }
    }
}

$out = @{ hookSpecificOutput = @{ hookEventName = 'SessionStart'; additionalContext = ($lines -join "`n") } }
if ($userMsg.Count -gt 0) { $out.systemMessage = ($userMsg -join ' ') }
Write-HookJson $out
exit 0
