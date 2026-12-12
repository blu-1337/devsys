# devsys license scan: inventories third-party dependencies, checks their licenses against
# devsys.json ownership.allowedLicenses, and writes docs/ownership/license-report.md + sbom.json (CycloneDX 1.5).
# Exit 0 = clean, 1 = a dependency needs attention (not allowed / unknown), 2 = scanner unavailable.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File license-scan.ps1 [-Project <dir>]
param([string]$Project = (Get-Location).Path)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib-licenses.ps1')
$Project = (Resolve-Path $Project).Path
$outDir = Join-Path $Project 'docs\ownership'
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Force $outDir | Out-Null }
$utf8 = New-Object Text.UTF8Encoding($false)

$allowed = @('MIT', 'ISC', 'Apache-2.0', 'BSD-2-Clause', 'BSD-3-Clause', '0BSD', 'Unlicense', 'Python-2.0', 'PSF-2.0')
foreach ($rel in @('devsys.json', '.claude\devsys.json')) {
    $p = Join-Path $Project $rel
    if (Test-Path $p) {
        try { $c = Get-Content -Raw -Encoding UTF8 $p | ConvertFrom-Json; if ($c.ownership.allowedLicenses) { $allowed = @($c.ownership.allowedLicenses) } } catch {}
        break
    }
}

# Map common license names (PyPI classifiers, npm, NuGet) to SPDX ids
function ConvertTo-Spdx([string]$name) {
    # "A; B" (several classifiers) -> normalize each part, de-duplicate
    $parts = @($name -split ';' | ForEach-Object { ConvertTo-SpdxOne $_ } | Where-Object { $_ } | Select-Object -Unique)
    if ($parts.Count -eq 0) { return 'UNKNOWN' }
    return ($parts -join '; ')
}
function ConvertTo-SpdxOne([string]$name) {
    $n = $name.Trim()
    $map = [ordered]@{
        '^(MIT|MIT License|Expat)$' = 'MIT'; '^ISC( License)?( \(ISCL\))?$' = 'ISC'
        '^(Apache( Software)?( License)?( 2\.0| Version 2\.0|-2\.0)?|Apache-2\.0)$' = 'Apache-2.0'
        '^(BSD|BSD License|BSD-3-Clause|New BSD|3-Clause BSD( License)?)$' = 'BSD-3-Clause'
        '^(BSD-2-Clause|Simplified BSD|2-Clause BSD( License)?)$' = 'BSD-2-Clause'
        '^(Python Software Foundation License|PSF-2\.0|PSF)$' = 'PSF-2.0'
        '^(Mozilla Public License 2\.0 \(MPL 2\.0\)|MPL-2\.0|MPL 2\.0)$' = 'MPL-2.0'
        '^(GNU Lesser General Public License.*|LGPL.*)$' = 'LGPL'
        '^(GNU Affero General Public License.*|AGPL.*)$' = 'AGPL'
        '^(GNU General Public License.*|GPL.*)$' = 'GPL'
        '^(The Unlicense \(Unlicense\)|Unlicense)$' = 'Unlicense'
        '^(Boost Software License.*|BSL-1\.0)$' = 'BSL-1.0'; '^(zlib( License)?|Zlib)$' = 'Zlib'
    }
    foreach ($k in $map.Keys) { if ($n -match $k) { return $map[$k] } }
    return $n
}
function Get-Status([string]$spdx) {
    $parts = $spdx -split '\s+(OR|AND)\s+|;\s*' | Where-Object { $_ -and $_ -notin @('OR', 'AND') }
    if ($spdx -match '\bOR\b' -and ($parts | Where-Object { $allowed -contains $_ })) { return 'allowed' }
    if ($parts.Count -gt 0 -and -not ($parts | Where-Object { $allowed -notcontains $_ })) { return 'allowed' }
    if ($spdx -match 'AGPL|(^|[^L])GPL') { return 'BLOCKED (copyleft)' }
    if (-not $spdx -or $spdx -eq 'UNKNOWN') { return 'REVIEW (unknown license)' }
    return 'REVIEW (not on allowed list)'
}

$deps = New-Object System.Collections.ArrayList
$notes = @()
$scannerMissing = $false
$prevEap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'

# --- Python (uv project or requirements files) ---
$reqFiles = @(Get-ChildItem $Project -Filter 'requirements*.txt' -File -ErrorAction SilentlyContinue)
$pyproject = Join-Path $Project 'pyproject.toml'
$pyReq = $null
if (Test-Path (Join-Path $Project 'uv.lock')) {
    $pyReq = Join-Path $env:TEMP ('devsys-req-' + [guid]::NewGuid().ToString('N').Substring(0, 6) + '.txt')
    Push-Location $Project; $null = & uv export --format requirements-txt --no-hashes --no-dev --no-emit-project -o $pyReq 2>&1; Pop-Location
} elseif ($reqFiles.Count -gt 0) { $pyReq = $reqFiles[0].FullName }
elseif ((Test-Path $pyproject) -and ((Get-Content -Raw $pyproject) -match '(?m)^dependencies\s*=\s*\[\s*"')) { $notes += 'pyproject.toml declares dependencies but has no uv.lock: run `uv lock` first.' }
if ($pyReq -and (Test-Path $pyReq) -and ((Get-Content $pyReq | Where-Object { $_ -match '^[A-Za-z0-9]' }).Count -gt 0)) {
    if (Get-Command uvx -ErrorAction SilentlyContinue) {
        $json = & uvx --quiet --with-requirements $pyReq pip-licenses --format=json --with-system 2>$null | Out-String
        try {
            $tool = @('pip-licenses', 'prettytable', 'wcwidth', 'tomli', 'pip')
            foreach ($d in ($json | ConvertFrom-Json)) {
                if ($tool -contains $d.Name.ToLower()) { continue }
                [void]$deps.Add([pscustomobject]@{ eco = 'python'; name = $d.Name; version = $d.Version; license = (ConvertTo-Spdx $d.License) })
            }
        } catch { $notes += 'Python scan failed to parse pip-licenses output.'; $scannerMissing = $true }
    } else { $notes += 'Python dependencies found but `uv` is not installed (winget install astral-sh.uv).'; $scannerMissing = $true }
}

# --- Node ---
if (Test-Path (Join-Path $Project 'package.json')) {
    if (Get-Command npx -ErrorAction SilentlyContinue) {
        Push-Location $Project
        $json = & npx --yes license-checker --json --production 2>$null | Out-String
        Pop-Location
        try {
            $o = $json | ConvertFrom-Json
            foreach ($k in $o.PSObject.Properties.Name) {
                $at = $k.LastIndexOf('@'); $nm = $k.Substring(0, $at); $ver = $k.Substring($at + 1)
                $lic = [string]$o.$k.licenses
                [void]$deps.Add([pscustomobject]@{ eco = 'node'; name = $nm; version = $ver; license = (ConvertTo-Spdx $lic) })
            }
        } catch { $notes += 'Node scan failed (run npm install first?).'; $scannerMissing = $true }
    } else { $notes += 'package.json found but Node.js is not installed (winget install OpenJS.NodeJS.LTS).'; $scannerMissing = $true }
}

# --- .NET ---
$csproj = @(Get-ChildItem $Project -Recurse -Include *.csproj, *.fsproj -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\(bin|obj)\\' })
if ($csproj.Count -gt 0) {
    if (Get-Command nuget-license -ErrorAction SilentlyContinue) {
        foreach ($p in $csproj) {
            $json = & nuget-license -i $p.FullName -o Json 2>$null | Out-String
            try {
                foreach ($d in ($json | ConvertFrom-Json)) {
                    [void]$deps.Add([pscustomobject]@{ eco = 'dotnet'; name = $d.PackageId; version = $d.PackageVersion; license = (ConvertTo-Spdx ([string]$d.License)) })
                }
            } catch { $notes += "NuGet scan failed for $($p.Name)." ; $scannerMissing = $true }
        }
    } else { $notes += '.NET project found but `nuget-license` is not installed (dotnet tool install --global nuget-license; needs the .NET SDK).'; $scannerMissing = $true }
}
# --- Vendored code (git submodules, third_party/, vendor/, external/ ...) ---
foreach ($v in (Get-VendoredComponents $Project)) { [void]$deps.Add($v) }
$ErrorActionPreference = $prevEap

# --- Results ---
$rows = @($deps | Sort-Object eco, name -Unique | ForEach-Object { $_ | Add-Member -NotePropertyName status -NotePropertyValue (Get-Status $_.license) -PassThru })
$bad = @($rows | Where-Object { $_.status -ne 'allowed' })
$date = Get-Date -Format 'yyyy-MM-dd'
$md = @("# License report", "", "Generated $date by devsys license-scan. Allowed licenses: $($allowed -join ', ').", "")
if ($rows.Count -eq 0 -and -not $scannerMissing) { $md += '**No third-party dependencies** (standard library / built-ins only). Nothing to review.' }
else {
    $md += "**$($rows.Count) dependencies, $($bad.Count) need attention.**", "", "| Ecosystem | Package | Version | License | Status |", "|---|---|---|---|---|"
    $md += $rows | ForEach-Object { "| $($_.eco) | $($_.name) | $($_.version) | $($_.license) | $($_.status) |" }
}
if ($notes) { $md += '', '## Notes'; $md += $notes | ForEach-Object { "- $_" } }
if ($bad.Count) { $md += '', '## What to do', '- BLOCKED (copyleft): remove or replace the package before shipping; GPL/AGPL can force the whole project open.', '- REVIEW: check the license text; if it is acceptable, add it to `ownership.allowedLicenses` in devsys.json with a one-line ADR saying why.' }
[IO.File]::WriteAllText((Join-Path $outDir 'license-report.md'), (($md -join "`n") + "`n"), $utf8)

$sbom = [ordered]@{
    bomFormat = 'CycloneDX'; specVersion = '1.5'; version = 1
    metadata = [ordered]@{ timestamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); tools = @(@{ name = 'devsys license-scan' }); component = @{ type = 'application'; name = (Split-Path $Project -Leaf) } }
    components = @($rows | ForEach-Object { [ordered]@{ type = 'library'; name = $_.name; version = $_.version; licenses = @(@{ license = @{ name = $_.license } }); properties = @(@{ name = 'devsys:ecosystem'; value = $_.eco }) } })
}
[IO.File]::WriteAllText((Join-Path $outDir 'sbom.json'), ($sbom | ConvertTo-Json -Depth 8), $utf8)

"license-scan: $($rows.Count) dependencies, $($bad.Count) need attention" + $(if ($scannerMissing) { ', scanner missing for part of the project' } else { '' })
$bad | ForEach-Object { "  $($_.status): $($_.eco) $($_.name) $($_.version) [$($_.license)]" }
if ($bad.Count) { exit 1 }
if ($scannerMissing) { exit 2 }
exit 0
