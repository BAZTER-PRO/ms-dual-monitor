# Dual Monitor Layouts

## Microsoft Store listing (en-US)

**Short description**

Restore your window layouts after connecting a monitor, waking your PC, or reconnecting to Remote Desktop.

**Description**

Dual Monitor Layouts remembers where your windows belong. When the display setup changes, it restores the size and position of supported windows for that setup. Keep separate layouts for your desk, laptop screen, and remote sessions, then switch between them without rearranging each window by hand.

- Save and restore layouts from the notification area.
- Keep snapshots for different tasks or monitor arrangements.
- Pause automatic restore or exclude apps from layout management.
- Manage launch at Windows sign-in from the tray menu's **Startup apps…** item.

Open the app once after installation to enable launch at future sign-ins. You can turn it on or off in Windows **Settings → Apps → Startup**. The tray icon may be under the notification area's hidden-icons arrow.

Dual Monitor Layouts is based on the open-source PersistentWindows project and is distributed under GNU GPL v3. Layout data stays on your device.

**Search terms**

dual monitor, window layout, restore window positions, multiple monitors, desktop layout

**Screenshot caption**

Save or restore a layout from the tray and choose which apps to exclude.

**Certification notes**

This is a WinForms desktop utility that runs in the notification area. Launch it from the Start menu and look for its two-screen icon, including under hidden icons. `runFullTrust` allows the app to use Windows desktop APIs to inspect and reposition existing windows. It runs with the signed-in user's privileges.

1. Open two ordinary desktop application windows and move them to known positions.
2. Right-click the tray icon and choose **Capture snapshot**. Move the windows and choose **Restore snapshot**. Check that the windows return to the captured positions.
3. Choose **Startup apps…** in the tray menu. Check that Windows Settings allows disabling **Dual Monitor Layouts**. Sign out and back in to verify that it stays disabled.

The Store manages updates. Existing MSI installations should be uninstalled separately before testing MSIX sign-in behavior.
