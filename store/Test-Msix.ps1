#Requires -Version 5.1
#Requires -RunAsAdministrator
[CmdletBinding()]
param([Parameter(Mandatory)][string]$PackagePath)

$ErrorActionPreference = 'Stop'
$identity = 'BAZTERPRO.DualMonitorLayouts.Test'
if (Get-AppxPackage -Name $identity) {
    throw 'Remove the existing test package before running this check.'
}

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class PackagedAppLauncher
{
    [ComImport, Guid("2e941141-7f97-4756-ba1d-9decde894a3d"),
     InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IApplicationActivationManager
    {
        void ActivateApplication(
            [MarshalAs(UnmanagedType.LPWStr)] string appId,
            [MarshalAs(UnmanagedType.LPWStr)] string arguments,
            uint options, out uint processId);
    }

    public static uint Launch(string appId)
    {
        var managerClass = Type.GetTypeFromCLSID(new Guid("45ba127d-10a8-46ea-8ab7-56ea9078943c"));
        var manager = (IApplicationActivationManager)Activator.CreateInstance(managerClass);
        try
        {
            uint processId;
            manager.ActivateApplication(appId, "-nogui -splash=0 -webpage_commander_window=0", 0, out processId);
            return processId;
        }
        finally
        {
            Marshal.ReleaseComObject(manager);
        }
    }
}
'@

$certificatePath = [IO.Path]::ChangeExtension($PackagePath, '.cer')
$certificate = [Security.Cryptography.X509Certificates.X509Certificate2]::new($certificatePath)
$trustedPath = "Cert:\LocalMachine\TrustedPeople\$($certificate.Thumbprint)"
$addedTrust = !(Test-Path -LiteralPath $trustedPath)
$appProcess = $null
try {
    if ($addedTrust) {
        Import-Certificate -FilePath $certificatePath -CertStoreLocation 'Cert:\LocalMachine\TrustedPeople' | Out-Null
    }
    Add-AppxPackage -Path $PackagePath
    $package = Get-AppxPackage -Name $identity
    if (!$package) { throw 'Test package installation was not registered.' }

    $manifest = Get-AppxPackageManifest -Package $package.PackageFullName
    $app = $manifest.Package.Applications.Application
    $task = $app.Extensions.Extension.StartupTask
    if ($task.TaskId -ne 'DualMonitorLayoutsStartup' -or $task.Enabled -ne 'true') {
        throw 'The installed manifest is missing the enabled sign-in startup task.'
    }

    $processId = [PackagedAppLauncher]::Launch("$($package.PackageFamilyName)!$($app.Id)")
    $appProcess = Get-Process -Id $processId
    $expectedPath = Join-Path $package.InstallLocation $app.Executable
    if ($appProcess.WaitForExit(5000)) {
        throw "The installed application exited after launch with code $($appProcess.ExitCode)."
    }
    if ($appProcess.Path -ne $expectedPath) {
        throw "Expected activation of '$expectedPath', got '$($appProcess.Path)'."
    }
    Write-Host "Installed and launched $($package.PackageFullName) in headless mode. Its manifest declares the enabled sign-in startup task."
} catch {
    Get-WinEvent -FilterHashtable @{ LogName = 'Application'; StartTime = (Get-Date).AddMinutes(-2) } -ErrorAction SilentlyContinue |
        Where-Object { $_.Message -match 'PersistentWindows\.exe' } |
        Select-Object -First 5 -ExpandProperty Message |
        Write-Host
    throw
} finally {
    try {
        if ($appProcess -and !$appProcess.HasExited) {
            Stop-Process -InputObject $appProcess -ErrorAction SilentlyContinue
            $null = $appProcess.WaitForExit(5000)
        }
        $installed = Get-AppxPackage -Name $identity
        if ($installed) { Remove-AppxPackage -Package $installed.PackageFullName }
    } finally {
        if ($addedTrust -and (Test-Path -LiteralPath $trustedPath)) {
            Remove-Item -LiteralPath $trustedPath
        }
        $certificate.Dispose()
    }
}
