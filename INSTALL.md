# Install reDiceable 3.0.0 (compiled app)

**Paper Pro:** this page describes the RM2 build. Use the separate [Paper Pro beta package and model-specific installer guide](docs/paper-pro.md).

## Easy Windows setup (recommended)

Download and extract the [Windows setup ZIP](dist/reDiceable-Setup-Windows.zip?raw=true). It contains two entry points and their shared helper:

- **Already have Xovi + AppLoad:** run `Install-Existing-AppLoad.ps1`.
- **Need Xovi + AppLoad:** run `Install-With-Xovi-AppLoad.ps1`.

Both automatically download and verify reDiceable 3.0.0. The second also sets up missing launcher components using pinned official downloads. See the [setup guide](installers/README.md) for commands, prerequisites, the interactive resource-table step, and recovery. These scripts support reMarkable 2 software 3.29.2.1. The manual/extracted-package workflow below is also available.

Download [reDiceable-3.0.0.zip](https://github.com/ChrisZannoni/reDiceable/raw/v3.0.0/dist/reDiceable-3.0.0.zip) from the repository's **v3.0.0** tag and extract it. No Qt SDK, WSL, or C++ build is needed. The ZIP contains compiled QML resources and the ARM native module together, its installer, file checksums, and the public SRD PDF/rendering tools. Personal saves and native notebooks are not included.

## Before installing

- Tested device: **reMarkable 2**, tablet software **3.29.2.1**, Qt **6.10.3**. This ARM build is not for Paper Pro/Move; other firmware versions are not verified.
- Install and verify compatible [Xovi](https://github.com/asivery/xovi) and [AppLoad](https://github.com/asivery/rm-appload) first, following those projects' instructions for your firmware. They are prerequisites and are not bundled. AppLoad should already open on your tablet.
- Connect USB and verify `ssh root@10.11.99.1`. Use your tablet's SSH password if prompted. Windows needs OpenSSH Client (`ssh` and `scp`).
- Close reDiceable and return to the tablet library before installing. The installer keeps a private rollback copy of existing app files and character data on the tablet. It does not upload a character save or modify native notebooks.

## Windows first install

Install Python 3 with `python` on PATH, then install the library-rendering dependency:

```powershell
python -m pip install 'PyMuPDF>=1.24'
```

Open PowerShell in the extracted `reDiceable-3.0.0` folder and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Install.ps1
```

The installer verifies file hashes, renders the bundled SRD into page/column PNGs on the laptop (several minutes and about 250 MB of space), uploads them, stages and replaces the compiled app files, and reloads Xovi. Internet is only needed to obtain Python/PyMuPDF and the release; rendering uses the bundled PDF. SSH may prompt for your password more than once. Open **AppLoad -> reDiceable** afterward.

For Wi-Fi SSH, add `-Tablet YOUR_TABLET_IP`.

## Upgrade when the library already works

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Install.ps1 -SkipLibrary
```

This reuses library images and needs neither Python nor a Qt SDK. To verify the extracted package without connecting or changing anything, use `-VerifyOnly`. Add `-SkipReload` to reload Xovi/AppLoad yourself.

## Manual install (Linux/macOS or an existing SSH workflow)

Render the library if it is not already installed:

```sh
python3 -m pip install 'PyMuPDF>=1.24'
python3 app/render-rule-pages.py
python3 app/render-column-pages.py
ssh root@10.11.99.1 'mkdir -p /home/root/xovi/exthome/appload/diceleaf/native /home/root/apps/diceleaf'
```

Back up `/home/root/.local/share/Diceleaf/Diceleaf/` and the installed app privately on the tablet, then upload:

```sh
scp app/resources.rcc root@10.11.99.1:/home/root/xovi/exthome/appload/diceleaf/resources.rcc.new
scp app/manifest.json root@10.11.99.1:/home/root/xovi/exthome/appload/diceleaf/manifest.json.new
scp app/icon.png root@10.11.99.1:/home/root/xovi/exthome/appload/diceleaf/icon.png.new
scp app/native/libdiceleafnative.so root@10.11.99.1:/home/root/xovi/exthome/appload/diceleaf/native/libdiceleafnative.so.new
scp app/native/qmldir root@10.11.99.1:/home/root/xovi/exthome/appload/diceleaf/native/qmldir.new
scp app/native/note-capture root@10.11.99.1:/home/root/xovi/exthome/appload/diceleaf/native/note-capture.new
scp -r app/rules-pages app/rules-pages-columns root@10.11.99.1:/home/root/apps/diceleaf/
ssh root@10.11.99.1 'cd /home/root/xovi/exthome/appload/diceleaf && mv resources.rcc.new resources.rcc && mv manifest.json.new manifest.json && mv icon.png.new icon.png && mv native/libdiceleafnative.so.new native/libdiceleafnative.so && mv native/qmldir.new native/qmldir && chmod 755 native/note-capture.new && mv native/note-capture.new native/note-capture'
```

Skip render commands and the library-directory upload when upgrading matching library images. Reload using your established Xovi/AppLoad procedure. Keep the `diceleaf` directory name: it preserves the existing app ID and save locations.

## Verify and recover

`dist/SHA256SUMS` gives the archive hash. `package-manifest.json` records each payload file's SHA-256 and source tag. These checks detect incomplete/altered downloads; obtain both from the trusted repository/tag.

Windows installer backups are at `/home/root/.local/share/reDiceable-install-backups/<timestamp>/`. They contain `app/` and, if existing data was present, `character-data/`. Keep the app closed while restoring a backup and restore only the files you intend to roll back. Native notebooks use reMarkable's own backup workflow.

If the app is missing, verify AppLoad compatibility and install paths. If reference pages are blank, rerun without `-SkipLibrary`. A firmware update can require a rebuilt native module.

SRD material is CC BY 4.0; see `NOTICE.md`. No reMarkable OS/SDK or Xovi/AppLoad binaries are included.

## App styles

Version 3.0.0 provides six styles under **... -> Settings/Backup -> App Style**. Classic is the default; the selection is saved across characters and retained on upgrades. Existing character data and refresh preferences are preserved.

## Notes in 3.0.0

The new Notes view is the default on a fresh install. Choose Notes, Typed notes or Native notes below the refresh options in Settings/Backup. The compiled package includes the required `native/note-capture` helper; manual installs must upload it too. Keep the app closed while upgrading. Notes images are separate from character JSON export; see the [Notes and backup guide](docs/notes.md). The native handwriting renderer is verified on RM2 software 3.29.2.1 only.
