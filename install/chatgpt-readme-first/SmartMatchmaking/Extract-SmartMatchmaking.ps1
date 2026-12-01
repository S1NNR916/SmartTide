[CmdletBinding()]
param(
    [string[]]$LogPath,
    [ValidateRange(1, 50)][int]$Latest = 1,
    [string]$LogDirectory = (Join-Path $env:APPDATA 'Fatshark\Darktide\console_logs')
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$pattern = 'SMM_DIAG\|v=(?:1\.0\.0|1\.1\.0|1\.1\.1|1\.2\.0|1\.3\.[0-3])\|seq=\d+\|attempt=\d+\|t=\d+(?:\.\d+)?\|event=[A-Z_]+(?:\|[A-Za-z_][A-Za-z0-9_]*=[A-Za-z0-9_.+\-]+)*'
$stagePattern = 'SMM_STAGE\|v=1\.3\.[1-3]\|run=\d+\|seq=\d+\|event=[A-Z_]+(?:\|[A-Za-z_][A-Za-z0-9_]*=[A-Za-z0-9_.+\-]+)*'
$regex = [regex]::new("(?:$pattern)|(?:$stagePattern)")
if ($LogPath -and $LogPath.Count -gt 0) {
    $files = @($LogPath | ForEach-Object {
        $item = Get-Item -LiteralPath $_ -ErrorAction Stop
        if ($item.PSIsContainer) { throw 'LogPath must identify a file.' }
        $item
    })
} else {
    if (-not (Test-Path -LiteralPath $LogDirectory -PathType Container)) {
        throw 'Darktide console_logs directory not found. Specify -LogPath.'
    }
    $files = @(Get-ChildItem -LiteralPath $LogDirectory -File -Filter 'console-*.log' |
        Sort-Object LastWriteTimeUtc -Descending | Select-Object -First $Latest |
        Sort-Object LastWriteTimeUtc)
}
if ($files.Count -eq 0) { throw 'No console log files found.' }
$logIndex = 0
$total = 0
foreach ($file in $files) {
    $logIndex++
    $rows = 0
    $stream = $null
    $reader = $null
    try {
        $stream = [System.IO.File]::Open($file.FullName, [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::Read, ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
        $reader = New-Object System.IO.StreamReader($stream)
        while (($line = $reader.ReadLine()) -ne $null) {
            $match = $regex.Match($line)
            if ($match.Success) {
                if ($rows -eq 0) { Write-Output "LOG_INDEX=$logIndex" }
                Write-Output $match.Value
                $rows++
                $total++
            }
        }
        Write-Output "LOG_INDEX=$logIndex|ROWS=$rows"
    } catch {
        Write-Output "LOG_INDEX=$logIndex|READ_ERROR"
    } finally {
        if ($null -ne $reader) { $reader.Dispose() }
        if ($null -ne $stream) { $stream.Dispose() }
    }
}
Write-Output "TOTAL_SMM_ROWS=$total"
if ($total -eq 0) { Write-Warning 'No SMM_DIAG or SMM_STAGE lines found. Check the mod is loaded and capture is enabled.' }
