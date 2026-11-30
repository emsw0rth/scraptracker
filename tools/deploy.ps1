<#
.SYNOPSIS
    Copies the ScrapTracker addon into the game's AddOns folder.

.DESCRIPTION
    Replaces <AddOnsPath>\ScrapTracker with a fresh copy of the project's
    ScrapTracker folder, so files deleted from the project are removed in game too.
    With -Build it first regenerates the data, lines and images.

    After deploying: use /reload in game for code changes, or fully restart the
    game if Scrappie's images changed.

.EXAMPLE
    .\tools\deploy.ps1
.EXAMPLE
    .\tools\deploy.ps1 -Build
#>
param(
    [string]$AddOnsPath = 'C:\Games\World of Warcraft\_forever_\Interface\AddOns',
    [switch]$Build
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path $root 'ScrapTracker'
$target = Join-Path $AddOnsPath 'ScrapTracker'

if (-not (Test-Path -LiteralPath $AddOnsPath -PathType Container)) {
    throw "AddOns folder not found: $AddOnsPath"
}

if ($Build) {
    foreach ($script in 'build_data.py', 'build_lines.py', 'convert_images.py') {
        Write-Host "Running $script..."
        & python (Join-Path $PSScriptRoot $script)
        if ($LASTEXITCODE -ne 0) { throw "$script failed; nothing was deployed." }
    }
}

if (Test-Path -LiteralPath $target) {
    Remove-Item -LiteralPath $target -Recurse -Force
}
Copy-Item -LiteralPath $source -Destination $AddOnsPath -Recurse

$count = (Get-ChildItem -LiteralPath $target -Recurse -File).Count
Write-Host "Deployed $count files to $target"
Write-Host 'In game: /reload for code changes, or restart the game if images changed.'
