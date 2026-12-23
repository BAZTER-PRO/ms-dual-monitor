# PersistentWindows
**English** | [한국어](README.ko.md)

This project addresses a long-standing [issue](https://answers.microsoft.com/en-us/windows/forum/windows_10-hardware/windows-10-multiple-display-windows-are-moved-and/2b9d5a18-45cc-4c50-b16e-fd95dbf27ff3?page=1&auth=1) in Windows 7, 10, and 11, where windows get repositioned after events such as the system waking up, external monitor connections or disconnections, changes in monitor resolution (e.g., exiting full-screen gaming), or during RDP reconnections. The code was forked from [ninjacrab.com/persistent-windows](http://www.ninjacrab.com/persistent-windows/).

> **This is a modified version.** BAZTER PRO has been changing it since December 2026. It is based on
> [kangyu-california/PersistentWindows](https://github.com/kangyu-california/PersistentWindows), which has the history of the
> original work. Main changes: programs are never launched from saved command lines, the self-updater was removed, and MSI and
> MSIX packages were added. The [commit history](https://github.com/BAZTER-PRO/ms-dual-monitor/commits/main) lists every change
> with its date. Like the original, it is licensed under the [GNU GPL v3](LICENSE) and comes without warranty.

## Original Description
> What is PersistentWindows?
>
> A poorly named utility that persists window positions and size when the monitor display count/resolution adjusts 
and restores back to its previous settings.
>
> For those of you with multi-monitors running on a mixture of DisplayPort and any other connection, you can run 
this tool and not have to worry about re-arranging when all is back to normal.

## Key Features
- Auto restore: Keeps track of window position changes, and automatically restores the desktop layout, including the taskbar position, to the last matching monitor setup.
- Supports remote desktop sessions with multiple display configurations.
- Instantly restore new window to it's last closing position, saving the effort of app developers to maintain window position history.
- Capture windows to disk: manually saves desktop layout capture to hard drive in liteDB format, so that closed windows can be restored to corresponding virtual desktop after PC reboot.
- Capture snapshot: manually saves desktop layout to ram. The window Z-order is preserved in the snapshot. Up to 36 snapshots ([0-9a-z]) can be taken for each display configuration.
- Automatically persists the location history of all windows (alive and closed) to hard drive in xml format, so that manual-restore-point (aka snapshot) and auto-restore-point will continue to function smoothly upon app upgrade/restart, even after PC reboot.
- Webpage commander to improve the efficiency of web browsing for all major web browsers using one-letter commands like in vi editor.
- Efficient window switching between foreground and background dual positions.
- Pause/resume auto restore.
- Manual MSI updates from this repository.
- For more Features and Commands, take a look at the [Quick Help page](Help.md)

## Installation

Install the BAZTER PRO MSI release from this repository. The per-user installer places
PersistentWindows in LocalAppData and creates a Startup-folder shortcut, so it starts
at the next sign-in. Uninstall it through Windows Settings; the shortcut is removed.

If the original PersistentWindows is installed, remove it first: run its `uninstall.bat` as administrator, then
`winget uninstall PersistentWindows` or delete its folder. Otherwise its logon task and this version both start at sign-in,
and the second one reports that another instance is running. Saved layouts from the same version are kept.

Updates are manual only. Download and install a new MSI from this repository when you
want to update. The application does not download or install releases itself.

For security, saved window layouts restore the positions of running applications only.
The application no longer launches programs from captured command lines.

### Windows on ARM

The Build workflow publishes a native ARM64 ZIP for Windows 11 on ARM with
.NET Framework 4.8.1. The ARM64 build and the MSI use the same source on `main`.

See [Microsoft Store packaging](store/README.md) for the MSIX build, listing assets,
and Windows sign-in startup behavior.

## Usage Instructions
- Run `PersistentWindows.exe` (preferably as administrator). Note that this app has no main window and its icon is hidden in the System Tray area on the taskbar by default.
- To have the icon always appear on the taskbar, flip on the PersistentWindows item in the taskbar settings.

  <img src="showicon.png" alt="taskbar setting" width="400" />
- Right click the PersistentWindows icon to show the menu, where the capture and restore actions can be selected.
  ![image](https://github.com/kangyu-california/PersistentWindows/assets/59128756/6a196d75-7d86-4bd3-8873-4a4d65cb3c30)

- To restore the taskbar position, avoid moving mouse when the icon turns red.
- To disable Webpage Commander, start the app with `-webpage_commander_window=0`.

## Privacy Statement
- PersistentWindows performs its duty by collecting following information:
  * window position
  * window size
  * window Z-order
  * window caption text
  * window class name   
  * process id and command line of the window
  * Ctrl, Alt, Shift key strokes when clicking or moving a window
  * Ctrl, Alt, Shift key strokes when selecting PersistentWindows menu items
  * key-stroke events when interacting with the PersistentWindows icon on taskbar
  * key-stroke events (only as webpage command shortcut), mouse click/scroll events and cursor position/shape in web browser when webpage commander window is activated (Alt + W)
- The history of keyboard/mouse events is typically erased 1 second after received
- Window information history is kept in ram or on the hard drive in LiteDB file format, waiting to be recalled by auto/manual restore
- PersistentWindows does not check for or download software updates.
  
## Known Issues
-  If PersistentWindows is not invoked by auto-start task, it may malfunction on fractionally scaled display (such as 125%, 150% etc), it is strongly suggested to override the high DPI scaling property of PersistentWindows.exe to "Application" via Properties->Compatibility->Change high DPI settings dialog from explorer, user needs to capture windows to disk immediately after relaunching PW w/ the new DPI setting.
![image](https://github.com/kangyu-california/PersistentWindows/assets/59128756/d410aa87-4552-42da-b7a4-e9d7ab1947b1)
- PersistentWindows can get stuck in a "busy" state (with a red icon in the System Tray) during a restore if one of the windows becomes unresponsive. You may find out the culprit window in Task Manager using "Analyze wait chain". The unresponsive app might need an immediate hot-upgrade, or need to be killed to let PersistentWindows proceed

  <img src="https://user-images.githubusercontent.com/59128756/184041561-5389f540-c61a-4ee7-90ff-f9f725ba3682.png" alt="image" width="500"/>
  <img src="https://user-images.githubusercontent.com/59128756/187988981-b2564618-2724-4e1e-a718-cd0786a4251e.png" alt="wait chain" width="500"/>

## Tips To Digest Before Reporting A Bug or Enhancement Request
- PersistentWindows provides a rich set of command line options for customization, check out [Quick Help page](Help.md) for a complete list of available options. [how to customize command line options](https://github.com/kangyu-california/PersistentWindows/discussions/313)
- The window Z-order can be restored in addition to the two-dimentional layout. This feature is enabled for manual snapshot restore only. To turn on Z-order fix for automatic restore, run PersistentWindows with -fix_zorder=1
- To help me diagnose a bug, please run Event Viewer, locate the "Windows Logs" -> "Application" section, then search for Event ID 9990 and 9999, and copy-paste the content of these events to the new issue report, as shown in the following example
  <img src="https://user-images.githubusercontent.com/59128756/190280503-a96ce57f-a6f0-4aad-9748-221bbb4f9207.png" alt="image" width="800"/>
- If there are too many events to report, click "Filter current log" from the Action panel in Event Viewer, choose all 9990 and 9999 events in last hour, then click "Save Filtered Log File As", select "Text (*.txt)" format, and attach the saved events file to the bug report
  
  ![image](https://github.com/kangyu-california/PersistentWindows/assets/59128756/ce4ee2e7-8662-4eb5-9a49-cbe53d30f911)
  




