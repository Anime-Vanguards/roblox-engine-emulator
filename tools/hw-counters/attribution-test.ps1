<#
.SYNOPSIS
Checks that attribution.ps1 prints r-engine's own failure message in Windows PowerShell 5.1.
#>
param([string]$REngine = (Join-Path $PSScriptRoot '..\..\target\release\r-engine.exe'))

$ErrorActionPreference = 'Stop'
$REngine = (Resolve-Path -LiteralPath $REngine).Path
$root = Join-Path $env:TEMP ('r-engine-hw-attribution-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $root | Out-Null
try {
    # Make the profile directory unwritable so r-engine fails without writing a profile.json.
    $blocked = Join-Path $root 'not-a-folder'
    [System.IO.File]::WriteAllText($blocked, 'x')
    $script = Join-Path $root 'attribution.ps1'
    $text = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'attribution.ps1')
    $outLine = @($text -split "`r?`n" | Where-Object { $_.StartsWith('$out = Join-Path ') })[0]
    $forcedOut = "`$out = '" + $blocked.Replace("'", "''") + "'"
    [System.IO.File]::WriteAllText($script, $text.Replace($outLine, $forcedOut))
    $output = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script -REngine $REngine) -join "`n"
    if ($LASTEXITCODE -ne 2 -or $output -notmatch 'could not run: r-engine exited' -or $output -notmatch '--profile-out') {
        throw "r-engine's failure message was not printed: $output"
    }
    if ($output -match 'NativeCommandError|CategoryInfo|FullyQualifiedErrorId') {
        throw "PowerShell decorated r-engine's output: $output"
    }
    Write-Host 'ok: r-engine printed its profile-output error without PowerShell error decoration'
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force
}
