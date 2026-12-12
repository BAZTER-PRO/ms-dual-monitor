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
            manager.ActivateApplication(appId, "-splash=0 -webpage_commander_window=0", 0, out processId);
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
$certificate = Import-Certificate -FilePath $certificatePath -CertStoreLocation 'Cert:\LocalMachine\TrustedPeople'
$appProcess = $null
try {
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
    if ($appProcess.Path -ne $expectedPath -or $appProcess.WaitForExit(5000)) {
        throw 'The installed application did not remain running after launch.'
    }
    Write-Host "Installed and launched $($package.PackageFullName). Its manifest declares the enabled sign-in startup task."
} finally {
    try {
        if ($appProcess -and !$appProcess.HasExited) {
            Stop-Process -InputObject $appProcess
            $null = $appProcess.WaitForExit(5000)
        }
        $installed = Get-AppxPackage -Name $identity
        if ($installed) { Remove-AppxPackage -Package $installed.PackageFullName }
    } finally {
        Remove-Item -LiteralPath "Cert:\LocalMachine\TrustedPeople\$($certificate.Thumbprint)"
    }
}
