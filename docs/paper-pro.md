# reDiceable for reMarkable Paper Pro — beta 36

This is a separate **ARM64** build of reDiceable 2.4.9 for **reMarkable Paper Pro (ferrari)**. It is not for Paper Pro Move, Paper Pure, or reMarkable 2. The RM2 download remains available separately. RM2 has advanced to 3.0.0 with a new native Notes renderer; that renderer is not yet ported to Paper Pro, so this model remains on 2.4.9 beta.36.

**Validation:** cross-compiled with the official Paper Pro SDK, with functional and UI checks under ARM64 CPU emulation at **1620 × 2160**. It has **not been tested on a physical Paper Pro**. Native notebook navigation, the on-screen keyboard, real pen/eraser input and color-screen refresh behavior still need hardware verification. Treat this as a preview rather than a hardware-certified release.

## Downloads

- [Easy Windows setup ZIP](https://github.com/ChrisZannoni/reDiceable/raw/paperpro-v2.4.9-beta.36/dist/reDiceable-Setup-PaperPro-Windows.zip)
- [Compiled Paper Pro app ZIP](https://github.com/ChrisZannoni/reDiceable/raw/paperpro-v2.4.9-beta.36/dist/reDiceable-2.4.9-PaperPro-beta.36.zip)
- [Archive checksums](https://github.com/ChrisZannoni/reDiceable/blob/paperpro-v2.4.9-beta.36/dist/SHA256SUMS)

No SDK, WSL, or compilation is needed to install either download. The setup ZIP downloads the compiled app and, if requested, the correct ARM64 launcher components. Keep all setup files together after extracting the ZIP.

## Compatibility and Developer Mode

The build targets **software 3.29.1.0 / SDK OS 6.0.112 / Qt 6.10.3**. The installer checks the architecture, the **ferrari** device identifier, and `/etc/os-release` **VERSION_ID=6.0.112**. The OS number differs from the version in Settings; the script rejects other OS versions. Later patches with the same OS ID have not been hardware verified.

Paper Pro requires **Developer Mode** for SSH and custom apps. **Enabling it performs a factory reset and erases local tablet data. Sync and back up your documents first.** Follow the [official Developer Mode instructions](https://developer.remarkable.com/documentation/developer-mode). Setup does not enable Developer Mode, reset the tablet, or change its boot security settings for you. If it is already enabled, leave it enabled.

1. On the tablet, enable Developer Mode manually after backing up, if needed. Finish tablet setup again afterward.
2. Find your root SSH password under Settings → General → Help → About → Copyrights and Licenses.
3. On Windows, install **OpenSSH Client** (`ssh` and `scp`) and **Python 3** with `python` on PATH. Setup creates a local Python environment and installs PyMuPDF there for the library renderer. Upgrades with `-SkipLibrary` need no Python.
4. Connect by USB, unlock the tablet, and return to the native library. Verify `ssh root@10.11.99.1`; check the host fingerprint, enter the tablet password, then type `exit`. Setup may prompt for that password several times and does not save it.
5. Extract the setup ZIP, then open PowerShell in its extracted folder. Allow at least 500 MB on the laptop and room for library images and backups on the tablet. First installation takes several minutes.

## Already have Xovi + AppLoad

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Install-PaperPro-Existing-AppLoad.ps1
```

This verifies the pinned app download and tablet, renders the included public SRD library, backs up existing app/character data privately on the tablet, installs the app, and reloads Xovi. It preserves your existing launcher files. Open **AppLoad → reDiceable** afterward.

## Need Xovi + AppLoad too

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Install-PaperPro-With-Xovi-AppLoad.ps1
```

This also downloads checksum-pinned **aarch64** releases from the official [Xovi extensions](https://github.com/asivery/rm-xovi-extensions) and [AppLoad](https://github.com/asivery/rm-appload) repositories. It installs missing components, preserves working components, and stops if an existing setup is incomplete. When the resource-table builder starts, **press Enter at its prompt and unlock the tablet if asked**. Wait for it to finish.

Xovi temporarily restarts the interface. Existing launcher files are backed up at `/home/root/.local/share/reDiceable-launcher-backups/<timestamp>/`; app and character backups are at `/home/root/.local/share/reDiceable-install-backups/<timestamp>/`. Native notebooks are not modified or downloaded. No launcher binaries are redistributed in the setup ZIP.

## Options, upgrades and recovery

- To upgrade while reusing the existing library, add `-SkipLibrary` to either command.
- To download and check files without connecting to a tablet, add `-DownloadOnly`.
- To choose the cache location, add `-WorkDirectory 'C:\path\to\downloads'`.
- For Wi-Fi, first enable SSH over Wi-Fi using the official developer instructions, then add `-Tablet YOUR_TABLET_IP`. USB is simpler.
- After rebooting, start Xovi again with `ssh root@10.11.99.1 /home/root/xovi/start`. The installer does not configure automatic startup or a triple-tap launcher.
- To return to stock, reboot or run `ssh root@10.11.99.1 /home/root/xovi/stock`.
- If the hashtable builder fails, setup attempts to restore the normal interface and stops. Reboot if necessary. Repair incomplete launchers using [upstream instructions](https://github.com/asivery/rm-xovi-extensions#to-install-xovi), then rerun setup.
- Keep rollback backups private. With the app closed, restore only the intended `app/` or `character-data/` files. Rebooting alone disables Xovi but does not uninstall the app or remove its saves.

For the compiled ZIP instead of easy setup: extract it, install Python/PyMuPDF, and run `powershell -NoProfile -ExecutionPolicy Bypass -File .\Install.ps1`. Xovi + AppLoad must already be installed. Add `-VerifyOnly` to verify the package offline or `-SkipLibrary` for an upgrade. This installer also rejects the wrong model/OS before uploading anything.

## What changed for Paper Pro

- Native module compiled as **AArch64 ELF64** using the ferrari SDK, rather than ARM32.
- UI uses the existing responsive layout at Paper Pro resolution, with explicit pagination.
- Beta in-app handwriting uses Qt tablet coordinates and eraser events; it does not open the RM2 pen device or apply the RM2 rotation transform. Native notebooks remain the recommended writing interface, pending Paper Pro verification.
- Character files and app ID remain compatible. The build does not automatically migrate saves from another tablet; use the app's private backup/export workflow.

The app's About screen reports the shared app version **2.4.9**; the download and manifest identify **PaperPro-beta.36**. Release tag: `paperpro-v2.4.9-beta.36`.

## Build and verify

Install the official [Paper Pro SDK](https://developer.remarkable.com/links), then source its `environment-setup-cortexa53-crypto-remarkable-linux` file. Configure with `cmake -S app -B build-paperpro -DREDICEABLE_PAPER_PRO=ON` and build. Generate `build-paperpro/resources.rcc` from `app/frontend.qrc` using the SDK's `rcc --binary`. Package with `python packaging/build-release.py --model paperpro`; it checks the module's ELF architecture. See `packaging/test-paperpro.sh` for the isolated ARM64 emulation checks. The SDK and emulator are build tools and are not redistributed.

## App styles

Version 2.4.9 provides six styles under **... -> Settings/Backup -> App Style**. Classic is the default; the selection is saved across characters and retained on upgrades. Existing character data and refresh preferences are preserved.
