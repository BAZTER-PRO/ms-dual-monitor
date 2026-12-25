# Build the Microsoft Store package

Use Windows with Visual Studio or Build Tools, MSBuild, the **.NET Framework 4.8 Developer Pack**, and the Windows SDK with MakeAppx. For an ARM64 package, install the **.NET Framework 4.8.1 Developer Pack**.

## Development package

```powershell
powershell.exe -NoProfile -File .\store\Build-Msix.ps1 -Development
```

The package and public test certificate are written to `bin\Store`. The development build uses a separate local test identity. On an isolated Windows test machine, use an elevated PowerShell to import the public `.cer` into `Cert:\LocalMachine\TrustedPeople`, then install the test package with `Add-AppxPackage -Path <path-to-test-msix>`. Remove the test package and certificate when done.

Launch **Dual Monitor Layouts (Test)** once from Start. The Windows startup task registers on the first launch and is enabled for the next sign-in. Use **Startup apps…** from the tray or **Windows Settings → Apps → Startup** to disable it. Test both sign-ins in an isolated Windows session.

The [Build workflow](../.github/workflows/build.yml) builds signed test packages on GitHub-hosted Windows x64 and ARM64 runners, installs and launches each package in headless mode, and checks its registered manifest. The workflow artifacts include the test packages, public certificates, and corresponding source.

## Store package

Reserve the listing name in Partner Center. Under **Product identity**, copy the package name, publisher, and publisher display name. Use the reserved listing name for `-DisplayName` if it differs from the working title.

```powershell
.\store\Build-Msix.ps1 -IdentityName '<Package/Identity/Name>' `
    -Publisher '<Package/Identity/Publisher>' `
    -PublisherDisplayName '<Package/Properties/PublisherDisplayName>' `
    -SourceUrl '<HTTPS URL to the complete source of this exact build>'
```

Pass `-Architecture arm64` for a native Windows 11 22H2+ package. Use the same version and product identity for each architecture. Build the upload packages from the exact public source revision linked above.

Use [Listing.md](Listing.md) for the English listing and certification notes, [StoreIcon.png](StoreIcon.png) for the 300 × 300 tile, [Tray-and-layout-rules.png](Tray-and-layout-rules.png) for the desktop screenshot, and the published [privacy policy](Privacy.md) for its public URL. Select the price and markets in Partner Center and validate the upload package. Link the exact corresponding source prominently from the Store listing and set **Additional license terms** to GNU GPL v3.

The MSIX includes the repository's GPL v3 text and the MIT notice from LiteDB 5.0.17. Microsoft signs the package for Store distribution.

## Microsoft Store listing art

`store/art` holds the Store logos (71, 150, 300 px), box art and poster art for Partner Center. They are generated from `store/StoreIcon.png`:

```powershell
python -m pip install pillow
python tools/store_art/build.py
python -m unittest discover -s tests -p "test_*.py"
```

Title, tagline and colours live in `tools/store_art/config.json`.
