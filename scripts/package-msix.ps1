# Builds an unsigned MSIX for Microsoft Store submission. Partner Center
# re-signs whatever it accepts; Microsoft documents that the signature need not
# chain to a trusted CA, not that an unsigned package is accepted. If an
# unsigned upload is rejected, upload a copy signed the way smoke-msix.ps1 does.
param(
    [Parameter(Mandatory)] [string] $Exe,
    [Parameter(Mandatory)] [string] $Ffmpeg,
    [Parameter(Mandatory)] [string] $FfmpegLicense,
    [Parameter(Mandatory)] [string] $Version,
    [Parameter(Mandatory)] [string] $IdentityName,
    [Parameter(Mandatory)] [string] $Publisher,
    [Parameter(Mandatory)] [string] $PublisherDisplayName,
    [Parameter(Mandatory)] [string] $OutFile
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$root = Split-Path -Parent $PSScriptRoot
$msix = Join-Path $root 'packaging/msix'

# The Store reserves the fourth part and requires it to be 0.
if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    throw "version '$Version' is not MAJOR.MINOR.PATCH"
}
$packageVersion = "$Version.0"

function Find-SdkTool([string] $name) {
    $tool = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\10.*\x64\$name" |
        Sort-Object { [version]$_.Directory.Parent.Name } |
        Select-Object -Last 1
    if (-not $tool) { throw "$name not found in the Windows SDK" }
    $tool.FullName
}

function Invoke-Tool([string] $tool, [string[]] $toolArgs) {
    & $tool @toolArgs
    if ($LASTEXITCODE -ne 0) { throw "$(Split-Path -Leaf $tool) exited with $LASTEXITCODE" }
}

$makeappx = Find-SdkTool 'makeappx.exe'
$makepri = Find-SdkTool 'makepri.exe'

$work = Join-Path ([IO.Path]::GetTempPath()) "imechen-msix-$PID"
$layout = Join-Path $work 'layout'
New-Item -ItemType Directory -Force $layout, "$layout/licenses" | Out-Null

try {
    # ffmpeg-sidecar looks for ffmpeg.exe next to the running exe, which is the
    # only place a packaged app can find it: the install directory is read-only.
    Copy-Item $Exe "$layout/imechen.exe"
    Copy-Item $Ffmpeg "$layout/ffmpeg.exe"
    Copy-Item "$root/crates/imechen-gpui/licenses/*" "$layout/licenses/"
    Copy-Item "$msix/FFMPEG-NOTICE.txt" "$layout/licenses/"
    Copy-Item $FfmpegLicense "$layout/licenses/ffmpeg-COPYING.txt"
    Copy-Item -Recurse "$msix/Assets" "$layout/Assets"

    # XML-escape: Publisher is a distinguished name and may contain '&' or quotes.
    $esc = { param($s) [Security.SecurityElement]::Escape($s) }
    $manifest = (Get-Content -Raw "$msix/AppxManifest.xml").
        Replace('@IDENTITY_NAME@', (& $esc $IdentityName)).
        Replace('@PUBLISHER_DISPLAY_NAME@', (& $esc $PublisherDisplayName)).
        Replace('@PUBLISHER@', (& $esc $Publisher)).
        Replace('@VERSION@', $packageVersion)
    if ($manifest -match '@[A-Z_]+@') { throw "unfilled placeholder $($Matches[0]) in AppxManifest.xml" }
    Set-Content -NoNewline -Encoding utf8 "$layout/AppxManifest.xml" $manifest

    # resources.pri maps Assets\Square44x44Logo.png etc. to the scale-/targetsize- files.
    $priconfig = Join-Path $work 'priconfig.xml'
    Invoke-Tool $makepri @('createconfig', '/cf', $priconfig, '/dq', 'ja-JP', '/pv', '10.0.0', '/o')
    # The default config splits scale/language resources into extra PRI files
    # meant for bundles; a single .msix needs them all in resources.pri.
    [xml]$config = Get-Content -Raw $priconfig
    foreach ($node in @($config.resources.SelectNodes('packaging'))) { [void]$config.resources.RemoveChild($node) }
    $config.Save($priconfig)
    Invoke-Tool $makepri @('new', '/pr', $layout, '/cf', $priconfig, '/mn', "$layout/AppxManifest.xml", '/of', "$layout/resources.pri", '/o')
    $pris = @(Get-ChildItem $layout -Filter '*.pri' | ForEach-Object Name)
    if ($pris.Count -ne 1 -or $pris[0] -ne 'resources.pri') { throw "expected only resources.pri, got: $($pris -join ', ')" }

    New-Item -ItemType Directory -Force (Split-Path -Parent $OutFile) | Out-Null
    Invoke-Tool $makeappx @('pack', '/d', $layout, '/p', $OutFile, '/o')
}
finally {
    Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
}
