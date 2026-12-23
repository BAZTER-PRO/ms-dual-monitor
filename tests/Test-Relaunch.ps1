# Checks the restart command line and the hand-over between two copies of the program.
$ErrorActionPreference = 'Stop'
$solution = Join-Path $PSScriptRoot '../Ninjacrab.PersistentWindows.Solution'
Add-Type -Path (Join-Path $solution 'SystrayShell/Relaunch.cs')
Add-Type -Namespace Native -Name Shell -MemberDefinition @'
[DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern System.IntPtr CommandLineToArgvW(string line, out int count);
public static string[] Split(string line) {
    int count; System.IntPtr list = CommandLineToArgvW("program.exe " + line, out count);
    var result = new string[count - 1];
    for (int i = 1; i < count; i++) result[i - 1] = Marshal.PtrToStringUni(Marshal.ReadIntPtr(list, i * System.IntPtr.Size));
    return result;
}
'@

function Assert-Equal($Expected, $Actual, [string] $Message) {
    if (($Expected -join '|') -cne ($Actual -join '|')) { throw "$Message`nExpected: $($Expected -join '|')`nActual:   $($Actual -join '|')" }
}

$options = @('-exclude_title', 'My "special" window', '-ignore_process', 'a;b', '-redirect', 'C:\Program Files\', '')
$first = [Native.Shell]::Split([PersistentWindows.SystrayShell.Relaunch]::Arguments([string[]] $options, 41))
Assert-Equal (@('-wait_taskbar', '-wait_exit', '41') + $options) $first 'The options of the user must survive a restart.'
$second = [Native.Shell]::Split([PersistentWindows.SystrayShell.Relaunch]::Arguments([string[]] $first, 42))
Assert-Equal (@('-wait_taskbar', '-wait_exit', '42') + $options) $second 'Restarting again must not pile up options.'

$previous = Start-Process ping.exe -ArgumentList '-n 3 127.0.0.1' -WindowStyle Hidden -PassThru
$null = $previous.Handle
[PersistentWindows.SystrayShell.Relaunch]::WaitForPrevious($previous.Id)
if (!$previous.HasExited) { throw 'The new copy did not wait for the previous one.' }
[PersistentWindows.SystrayShell.Relaunch]::WaitForPrevious($previous.Id)

$translations = Get-Content -LiteralPath (Join-Path $solution 'translations.json') -Raw -Encoding UTF8 | ConvertFrom-Json
if (!$translations.'msg.missingPrograms'.en) { throw 'The missing programs notice has no text.' }
Write-Host 'Relaunch tests passed.'
