#Requires -Version 5.1
[CmdletBinding(DefaultParameterSetName = 'Store')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Store')]
    [string]$IdentityName,
    [Parameter(Mandatory, ParameterSetName = 'Store')]
    [string]$Publisher,
    [Parameter(Mandatory, ParameterSetName = 'Store')]
    [string]$PublisherDisplayName,
    [Parameter(Mandatory, ParameterSetName = 'Store')]
    [uri]$SourceUrl,
    [Parameter(Mandatory, ParameterSetName = 'Development')]
    [switch]$Development,
    [string]$DisplayName = 'Dual Monitor Layouts',
    [ValidateSet('x64', 'arm64')]
    [string]$Architecture = 'x64',
    [ValidatePattern('^\d+\.\d+\.\d+\.0$')]
    [string]$Version = '5.78.1.0'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$programFilesX86 = ${env:ProgramFiles(x86)}
$msbuild = (Get-Command msbuild.exe -ErrorAction SilentlyContinue).Source
if (!$msbuild) {
    $vswhere = Join-Path $programFilesX86 'Microsoft Visual Studio\Installer\vswhere.exe'
    $msbuild = & $vswhere -latest -products '*' -requires Microsoft.Component.MSBuild -find 'MSBuild\Current\Bin\MSBuild.exe' | Select-Object -First 1
}
$sdkArchitecture = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant()
$sdkBin = Join-Path $programFilesX86 'Windows Kits\10\bin'
$makeAppx = Get-ChildItem -LiteralPath $sdkBin -Directory |
    Where-Object { $_.Name -match '^\d+\.\d+\.\d+\.\d+$' } |
    Sort-Object { [version]$_.Name } -Descending |
    ForEach-Object {
        Join-Path $_.FullName "$sdkArchitecture\makeappx.exe"
        if ($sdkArchitecture -ne 'x64') { Join-Path $_.FullName 'x64\makeappx.exe' }
    } |
    Where-Object { Test-Path -LiteralPath $_ } |
    Select-Object -First 1
if (!$msbuild -or !$makeAppx) {
    throw 'Install Visual Studio Build Tools and a Windows SDK with MakeAppx.'
}
if (!$Development -and (!$SourceUrl.IsAbsoluteUri -or $SourceUrl.Scheme -ne 'https')) {
    throw 'Provide an HTTPS URL for the complete source of this release.'
}

[xml]$manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'AppxManifest.xml') -Raw
if ($Development) {
    $DisplayName += ' (Test)'
} else {
    $manifest.Package.Identity.Name = $IdentityName
    $manifest.Package.Identity.Publisher = $Publisher
    $manifest.Package.Properties.PublisherDisplayName = $PublisherDisplayName
}
$manifest.Package.Identity.Version = $Version
$manifest.Package.Identity.ProcessorArchitecture = $Architecture
$manifest.Package.Properties.DisplayName = $DisplayName
$app = $manifest.Package.Applications.Application
$app.VisualElements.DisplayName = $DisplayName
$app.Extensions.Extension.StartupTask.DisplayName = $DisplayName
if ($Architecture -eq 'arm64') {
    $manifest.Package.Dependencies.TargetDeviceFamily.MinVersion = '10.0.22621.0'
}

$output = Join-Path $root 'bin\Store'
$stage = Join-Path $output ([guid]::NewGuid().ToString('N'))
$appFiles = Join-Path $stage 'app'
$layout = Join-Path $stage 'package'
$assets = Join-Path $layout 'Assets'
$licenses = Join-Path $layout 'Licenses'
New-Item -ItemType Directory -Path $appFiles, $assets, $licenses -Force | Out-Null
try {
    $framework = if ($Architecture -eq 'arm64') { 'v4.8.1' } else { 'v4.8' }
    $solution = Join-Path $root 'Ninjacrab.PersistentWindows.Solution\Ninjacrab.PersistentWindows.Solution.sln'
    & $msbuild $solution /restore /t:Rebuild /m /v:minimal /p:Configuration=Release '/p:Platform=Any CPU' "/p:PlatformTarget=$Architecture" "/p:TargetFrameworkVersion=$framework" "/p:OutDir=$appFiles"
    if ($LASTEXITCODE -ne 0) { throw "MSBuild failed with exit code $LASTEXITCODE." }

    $exe = [IO.File]::ReadAllBytes((Join-Path $appFiles 'PersistentWindows.exe'))
    $machine = [BitConverter]::ToUInt16($exe, [BitConverter]::ToInt32($exe, 60) + 4)
    $expectedMachine = if ($Architecture -eq 'arm64') { 0xAA64 } else { 0x8664 }
    if ($machine -ne $expectedMachine) {
        throw ('Unexpected executable architecture for {0}: 0x{1:X4}' -f $Architecture, $machine)
    }

    foreach ($file in 'PersistentWindows.exe', 'PersistentWindows.exe.config', 'PersistentWindows.Common.dll', 'LiteDB.dll', 'translations.json') {
        Copy-Item -LiteralPath (Join-Path $appFiles $file) -Destination $layout
    }

    Copy-Item -LiteralPath (Join-Path $root 'LICENSE') -Destination (Join-Path $licenses 'GPL-3.0.txt')
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'LiteDB-LICENSE.txt') -Destination (Join-Path $licenses 'LiteDB-MIT.txt')
    if (!$Development) {
        "Complete corresponding source for this distribution: $SourceUrl" |
            Set-Content -LiteralPath (Join-Path $licenses 'Source.txt') -Encoding UTF8
    }

    Add-Type -AssemblyName System.Drawing
    $art = [Drawing.Bitmap]::new((Join-Path $PSScriptRoot 'StoreIcon.png'))
    try {
        foreach ($logo in @{ StoreLogo = 50; Square150x150Logo = 150; Square44x44Logo = 44 }.GetEnumerator()) {
            $bitmap = [Drawing.Bitmap]::new($logo.Value, $logo.Value, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
            $graphics = [Drawing.Graphics]::FromImage($bitmap)
            try {
                $graphics.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceCopy
                $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $graphics.DrawImage($art, 0, 0, $logo.Value, $logo.Value)
                $bitmap.Save((Join-Path $assets "$($logo.Key).png"), [Drawing.Imaging.ImageFormat]::Png)
            } finally {
                $graphics.Dispose()
                $bitmap.Dispose()
            }
        }
    } finally {
        $art.Dispose()
    }

    $manifest.Save((Join-Path $layout 'AppxManifest.xml'))
    $variant = if ($Development) { 'test' } else { 'store' }
    $packageName = "DualMonitorLayouts-$Version-$Architecture-$variant.msix"
    $stagedPackage = Join-Path $stage $packageName
    & $makeAppx pack /d $layout /p $stagedPackage
    if ($LASTEXITCODE -ne 0) { throw "MakeAppx failed with exit code $LASTEXITCODE." }

    if ($Development) {
        $signTool = Join-Path (Split-Path $makeAppx -Parent) 'signtool.exe'
        $certificate = New-SelfSignedCertificate -Type CodeSigningCert -KeyExportPolicy NonExportable `
            -Subject $manifest.Package.Identity.Publisher -CertStoreLocation 'Cert:\CurrentUser\My' `
            -NotAfter (Get-Date).AddDays(30)
        try {
            & $signTool sign /fd SHA256 /sha1 $certificate.Thumbprint $stagedPackage
            if ($LASTEXITCODE -ne 0) { throw "SignTool failed with exit code $LASTEXITCODE." }
            $certificateName = [IO.Path]::ChangeExtension($packageName, '.cer')
            $stagedCertificate = Join-Path $stage $certificateName
            Export-Certificate -Cert $certificate -FilePath $stagedCertificate | Out-Null
            Move-Item -LiteralPath $stagedCertificate -Destination (Join-Path $output $certificateName) -Force
        } finally {
            Remove-Item -LiteralPath "Cert:\CurrentUser\My\$($certificate.Thumbprint)" -DeleteKey
        }
    }
    Move-Item -LiteralPath $stagedPackage -Destination (Join-Path $output $packageName) -Force
    Get-Item -LiteralPath (Join-Path $output $packageName)
} finally {
    $resolvedStage = (Resolve-Path -LiteralPath $stage).ProviderPath
    $resolvedOutput = (Resolve-Path -LiteralPath $output).ProviderPath
    if ((Split-Path $resolvedStage -Parent) -ne $resolvedOutput) {
        throw "Unexpected package staging directory: $resolvedStage"
    }
    Remove-Item -LiteralPath $resolvedStage -Recurse -Force
}
