# Shared license helpers for devsys scripts (dot-source this file).

function Get-LicenseFromText([string]$text) {
    # Classify a license file's text by distinctive phrases. Order matters (AGPL/LGPL before GPL).
    if (-not $text) { return 'UNKNOWN' }
    $t = ($text.Substring(0, [Math]::Min(6000, $text.Length)) -replace '\s+', ' ')
    if ($t -match 'GNU AFFERO GENERAL PUBLIC LICENSE') { return 'AGPL' }
    if ($t -match 'GNU LESSER GENERAL PUBLIC LICENSE|GNU LIBRARY GENERAL PUBLIC LICENSE') { return 'LGPL' }
    if ($t -match 'GNU GENERAL PUBLIC LICENSE') { return 'GPL' }
    if ($t -match 'Mozilla Public License,? [Vv]ersion 2\.0') { return 'MPL-2.0' }
    if ($t -match 'Apache License,?\s+Version 2\.0') { return 'Apache-2.0' }
    if ($t -match 'Boost Software License') { return 'BSL-1.0' }
    if ($t -match 'Permission to use, copy, modify, and(/or)? distribute this software for any purpose with or without fee') { return 'ISC' }
    if ($t -match 'Permission is hereby granted, free of charge, to any person obtaining a copy') { return 'MIT' }
    if ($t -match 'Neither the name of') { return 'BSD-3-Clause' }
    if ($t -match 'Redistribution and use in source and binary forms') { return 'BSD-2-Clause' }
    if ($t -match "This software is provided 'as-is', without any express or implied\s+warranty" -or $t -match 'zlib License') { return 'Zlib' }
    if ($t -match 'This is free and unencumbered software released into the public domain') { return 'Unlicense' }
    if ($t -match 'All rights reserved' -and $t -notmatch 'Redistribution|Permission') { return 'PROPRIETARY' }
    return 'UNKNOWN'
}

function Get-VendoredComponents([string]$Project) {
    # Third-party code copied or submoduled into the repo: git submodules plus top-level vendor folders.
    $dirs = New-Object System.Collections.ArrayList
    $gm = Join-Path $Project '.gitmodules'
    if (Test-Path $gm) {
        foreach ($line in (Get-Content -Encoding UTF8 $gm)) {
            if ($line -match '^\s*path\s*=\s*(.+)$') { [void]$dirs.Add((Join-Path $Project $Matches[1].Trim())) }
        }
    }
    foreach ($v in @('third_party', 'third-party', 'thirdparty', 'vendor', 'external', 'extern', 'deps', 'libs')) {
        $vp = Join-Path $Project $v
        if (Test-Path $vp -PathType Container) {
            Get-ChildItem $vp -Directory -ErrorAction SilentlyContinue | ForEach-Object { if ($dirs -notcontains $_.FullName) { [void]$dirs.Add($_.FullName) } }
        }
    }
    $out = @()
    foreach ($d in ($dirs | Select-Object -Unique)) {
        if (-not (Test-Path $d)) { continue }
        $lf = Get-ChildItem $d -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^(LICEN[CS]E|COPYING|COPYRIGHT|UNLICENSE)(\..*)?$' } | Select-Object -First 1
        $lic = 'UNKNOWN'
        if ($lf) { $lic = Get-LicenseFromText ([IO.File]::ReadAllText($lf.FullName)) }
        $out += [pscustomobject]@{ eco = 'vendored'; name = $d.Substring($Project.Length).TrimStart('\', '/'); version = ''; license = $lic }
    }
    return $out
}

function Test-CopyleftLicense([string]$spdx) { return ($spdx -match 'AGPL|(^|[^L])GPL') }
