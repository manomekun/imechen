# Checks that the ffmpeg about to be bundled has what imechen uses, then
# installs the MSIX on a throwaway CI machine and checks that it launches.
# Needs admin: the test certificate goes into the machine-wide TrustedPeople store.
param(
    [Parameter(Mandatory)] [string] $Msix,
    [Parameter(Mandatory)] [string] $Ffmpeg,
    [Parameter(Mandatory)] [string] $IdentityName,
    [Parameter(Mandatory)] [string] $Publisher
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# Checked before packaging rather than in the install directory: files under
# WindowsApps cannot be started from outside the package.
$Ffmpeg = (Resolve-Path $Ffmpeg).Path
$encoders = & $Ffmpeg -hide_banner -encoders
foreach ($name in 'libx264', 'libvpx-vp9', 'libopus') {
    if (-not ($encoders -match "\s$name\s")) { throw "bundled ffmpeg lacks the $name encoder" }
}
$decoders = & $Ffmpeg -hide_banner -decoders
if (-not ($decoders -match '\slibdav1d\s')) { throw 'bundled ffmpeg lacks the libdav1d decoder' }
# FFMPEG-NOTICE.txt states GPLv3; a build without --enable-version3 would be GPLv2.
$buildconf = (& $Ffmpeg -hide_banner -buildconf) -join ' '
foreach ($flag in '--enable-gpl', '--enable-version3') {
    if (-not $buildconf.Contains($flag)) { throw "bundled ffmpeg was not configured with $flag" }
}

$signtool = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\10.*\x64\signtool.exe" |
    Sort-Object { [version]$_.Directory.Parent.Name } |
    Select-Object -Last 1

# Sideloading only accepts packages signed by a certificate whose subject equals Identity Publisher.
$cert = New-SelfSignedCertificate -Type Custom -KeyUsage DigitalSignature `
    -CertStoreLocation 'Cert:\CurrentUser\My' -Subject $Publisher `
    -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
$signed = Join-Path ([IO.Path]::GetTempPath()) 'imechen-smoke.msix'
Copy-Item $Msix $signed
& $signtool.FullName sign /fd SHA256 /sha1 $cert.Thumbprint /s My $signed
if ($LASTEXITCODE -ne 0) { throw "signtool exited with $LASTEXITCODE" }

$cer = Join-Path ([IO.Path]::GetTempPath()) 'imechen-smoke.cer'
Export-Certificate -Cert $cert -FilePath $cer | Out-Null
Import-Certificate -FilePath $cer -CertStoreLocation 'Cert:\LocalMachine\TrustedPeople' | Out-Null

# The Store installs this framework dependency itself; sideloading does not.
if (-not (Get-AppxPackage -Name 'Microsoft.VCLibs.140.00.UWPDesktop' | Where-Object Architecture -eq 'X64')) {
    $vclibs = Join-Path ([IO.Path]::GetTempPath()) 'vclibs.appx'
    Invoke-WebRequest 'https://aka.ms/Microsoft.VCLibs.x64.14.00.Desktop.appx' -OutFile $vclibs
    Add-AppxPackage $vclibs
}

Add-AppxPackage $signed
$pkg = Get-AppxPackage -Name $IdentityName
if (-not $pkg) { throw "$IdentityName is not installed" }
Write-Host "installed $($pkg.PackageFullName) at $($pkg.InstallLocation)"

Start-Process "shell:AppsFolder\$($pkg.PackageFamilyName)!imechen"
Start-Sleep -Seconds 15
$proc = Get-Process -Name imechen -ErrorAction SilentlyContinue
if (-not $proc) { throw 'imechen exited within 15 seconds of launch' }
Write-Host "imechen is running (pid $($proc.Id -join ', '))"
$proc | Stop-Process -Force

Remove-AppxPackage $pkg.PackageFullName
