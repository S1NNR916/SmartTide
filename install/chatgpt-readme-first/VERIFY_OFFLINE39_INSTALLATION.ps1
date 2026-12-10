[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$InstalledModsPath,
    [string]$ManifestPath = (Join-Path $PSScriptRoot 'MANIFEST_SHA256.txt'),
    [string]$ExpectedManifestSha256 = '',
    [string[]]$KnownRuntimeDataRelativePath = @()
)

$ErrorActionPreference = 'Stop'
# READ ONLY. Never writes, deletes, repairs, starts a process, changes settings,
# or accesses an account. Expected paths refer to a separately extracted
# OFFLINE39 installation manifest, not a manifest from an unknown installation.
function Fail([string]$Message) {
    Write-Output "VERIFIER_ERROR=$Message"
    exit 2
}
function RelativeKey([string]$Value) {
    $v = $Value.Replace('\','/')
    if ([string]::IsNullOrWhiteSpace($v) -or $v.StartsWith('/') -or
        $v.Contains(':') -or $v.Contains('//') -or
        @($v.Split('/') | Where-Object { $_ -eq '.' -or $_ -eq '..' -or $_ -eq '' }).Count -gt 0) {
        throw "Invalid relative path: $Value"
    }
    return $v
}
try {
    $rootItem = Get-Item -LiteralPath $InstalledModsPath -Force
    if (-not $rootItem.PSIsContainer -or
        ($rootItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        Fail 'InstalledModsPath must be a real mods directory, not a reparse point.'
    }
    $root = $rootItem.FullName.TrimEnd('\','/')
    $mf = Get-Item -LiteralPath $ManifestPath -Force
    if ($mf.PSIsContainer -or ($mf.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        Fail 'Manifest must be a regular file from the extracted checkpoint.'
    }
    $manifestHash = (Get-FileHash -LiteralPath $mf.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ExpectedManifestSha256) {
        if ($ExpectedManifestSha256 -notmatch '^[0-9a-fA-F]{64}$' -or
            $manifestHash -ne $ExpectedManifestSha256.ToLowerInvariant()) {
            Fail "Expected manifest hash mismatch. Actual=$manifestHash"
        }
    }
    Write-Output "MODE=READ_ONLY|ROOT=$root"
    Write-Output "MANIFEST_SHA256=$manifestHash"
    $expected = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::OrdinalIgnoreCase)
    $knownRoots = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $seenManifest = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($line in Get-Content -LiteralPath $mf.FullName -Encoding UTF8) {
        if ($line -notmatch '^([0-9a-fA-F]{64})  (.+)$') { Fail 'Malformed manifest row.' }
        $hash = $Matches[1].ToLowerInvariant()
        $path = RelativeKey $Matches[2]
        if (-not $seenManifest.Add($path)) { Fail "Duplicate manifest path: $path" }
        if ($path.StartsWith('mods/', [StringComparison]::OrdinalIgnoreCase)) {
            $rel = RelativeKey $path.Substring(5)
            $expected.Add($rel,$hash)
            if ($rel.Contains('/')) { [void]$knownRoots.Add($rel.Split('/')[0]) }
        }
    }
    if ($expected.Count -ne 1243 -or -not $expected.ContainsKey('mod_load_order.txt')) {
        Fail "Manifest does not describe the expected OFFLINE39 mods scope (1243 files): $($expected.Count)"
    }
    $declared = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($value in $KnownRuntimeDataRelativePath) {
        $rel = RelativeKey $value
        if ($expected.ContainsKey($rel) -or -not $rel.Contains('/') -or
            -not $knownRoots.Contains($rel.Split('/')[0]) -or
            [IO.Path]::GetExtension($rel).ToLowerInvariant() -notin @('.log','.json','.txt','.csv','.dat','.cfg','.cache','.tmp')) {
            Fail "Runtime-data declaration is not an allowed non-source extra in a known mod: $rel"
        }
        [void]$declared.Add($rel)
    }
    $actual = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([StringComparer]::OrdinalIgnoreCase)
    $stack = New-Object 'System.Collections.Generic.Stack[string]'
    $stack.Push($root)
    $scanErrors = 0
    $unknownRoots = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    while ($stack.Count -gt 0) {
        $directory = $stack.Pop()
        try {
            $children = @(Get-ChildItem -LiteralPath $directory -Force -ErrorAction Stop)
        } catch {
            Write-Output "SCAN_ERROR|$directory|$($_.Exception.Message)"
            $scanErrors++
            continue
        }
        foreach ($child in $children) {
            $rel = RelativeKey $child.FullName.Substring($root.Length+1)
            if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                Write-Output "UNVERIFIED_REPARSE_POINT|$rel"
                $scanErrors++
                continue
            }
            if ($child.PSIsContainer) {
                if (-not $rel.Contains('/') -and -not $knownRoots.Contains($rel)) {
                    [void]$unknownRoots.Add($rel)
                }
                $stack.Push($child.FullName)
            } else {
                if ($actual.ContainsKey($rel)) {
                    Write-Output "DUPLICATE_ACTUAL_PATH|$rel"
                    $scanErrors++
                } else {
                    $actual.Add($rel,$child.FullName)
                }
            }
        }
    }
    $matched=0; $missing=0; $changed=0; $unexpected=0; $operatorData=0; $unreadable=0
    foreach ($rel in ($expected.Keys | Sort-Object)) {
        if (-not $actual.ContainsKey($rel)) {
            Write-Output "MISSING|$rel|expected=$($expected[$rel])"
            $missing++
            continue
        }
        try {
            $hash=(Get-FileHash -LiteralPath $actual[$rel] -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($hash -eq $expected[$rel]) { $matched++ } else {
                Write-Output "CHANGED|$rel|expected=$($expected[$rel])|actual=$hash"
                $changed++
            }
        } catch {
            Write-Output "UNREADABLE|$rel|$($_.Exception.Message)"
            $unreadable++
        }
    }
    foreach ($dir in ($unknownRoots | Sort-Object)) {
        Write-Output "UNEXPECTED_MOD_DIRECTORY|$dir"
        $unexpected++
    }
    foreach ($rel in ($actual.Keys | Sort-Object)) {
        if ($expected.ContainsKey($rel)) { continue }
        $ext=[IO.Path]::GetExtension($rel).ToLowerInvariant()
        if ($declared.Contains($rel)) {
            Write-Output "OPERATOR_DECLARED_RUNTIME_DATA|$rel|not independently certified"
            $operatorData++
        } else {
            if ($ext -in @('.lua','.luac','.mod','.dll','.exe','.package','.patch','.bundle','.ps1','.cmd','.bat','.py')) {
                Write-Output "UNEXPECTED_SOURCE_OR_BINARY|$rel"
            } elseif ($rel.Contains('/') -and -not $knownRoots.Contains($rel.Split('/')[0])) {
                Write-Output "UNEXPECTED_MOD_FILE|$rel"
            } else {
                Write-Output "UNEXPECTED_DATA_REQUIRES_REVIEW|$rel"
            }
            $unexpected++
        }
    }
    $markerPath='BetterInventory/scripts/mods/BetterInventory/BetterInventory.lua'
    if ($actual.ContainsKey($markerPath)) {
        try {
            $markers=@(Select-String -LiteralPath $actual[$markerPath] -Pattern 'NEXT68\.1_SOURCE_ID release=')
            foreach ($marker in $markers) { Write-Output "INSTALLED_MARKER|$($marker.Line.Trim())" }
        } catch { Write-Output 'INSTALLED_MARKER=UNREADABLE' }
    }
    Write-Output "EXPECTED=$($expected.Count)|MATCHED=$matched|MISSING=$missing|CHANGED=$changed|UNEXPECTED=$unexpected|DECLARED_RUNTIME_DATA=$operatorData|UNREADABLE=$unreadable|SCAN_ERRORS=$scanErrors"
    Write-Output 'NOTE=APPDATA runtime settings/logs outside mods are not part of this verification. Extra files inside mods are never silently ignored.'
    if ($missing -eq 0 -and $changed -eq 0 -and $unexpected -eq 0 -and $unreadable -eq 0 -and $scanErrors -eq 0) {
        if ($operatorData -eq 0) { Write-Output 'MOD_TREE_IDENTITY=EXACT_MATCH' }
        else { Write-Output 'MOD_TREE_IDENTITY=EXPECTED_BYTES_MATCH_WITH_OPERATOR_DECLARED_EXTRAS' }
        exit 0
    }
    Write-Output 'MOD_TREE_IDENTITY=NOT_VERIFIED'
    exit 1
} catch {
    Fail $_.Exception.Message
}
