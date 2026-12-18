# Easy Windows setup

Download [reDiceable-Setup-Windows.zip](../dist/reDiceable-Setup-Windows.zip?raw=true), right-click it, choose **Extract All**, and open the extracted folder. Keep all scripts and targets.json together. No Git, Qt SDK, WSL, or compilation is needed.

These installers support **reMarkable 2 running software 3.29.2.1**. They check the model, CPU architecture and software before changing the tablet. Other firmware and Paper Pro/Move are not supported by this build.

**Paper Pro:** use the separate [Paper Pro beta download and guide](../docs/paper-pro.md) and the **Install-PaperPro-** entry points. They select ARM64 binaries and reject RM2/Move. Developer Mode is required; read the guide's backup/reset instructions first.

## Before starting

1. Connect the tablet by USB, unlock it, and return to the normal library screen.
2. Install Windows **OpenSSH Client** if `ssh` or `scp` is missing (Settings → System → Optional features).
3. Install **Python 3** with `python` available on PATH. Setup installs PyMuPDF in its own local Python environment for rendering the reference library. An upgrade with `-SkipLibrary` does not need Python.
4. Find the tablet's SSH password in Settings → General → Help → Copyrights and licenses. Verify `ssh root@10.11.99.1`; type `exit` to return. Check the host fingerprint when connecting. Setup uses normal SSH prompts; it does not save your password. You may be prompted several times.

Open PowerShell in the extracted folder (right-click empty space → Open in Terminal).

## I already have Xovi + AppLoad

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Install-Existing-AppLoad.ps1
```

This downloads the compiled reDiceable release, checks its checksum and payload, checks the tablet and launcher, renders and uploads the reference library, installs the app, and reloads Xovi. It preserves your launcher installation.

## I need Xovi + AppLoad too

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Install-With-Xovi-AppLoad.ps1
```

This also downloads checksum-pinned ARM32 releases of Xovi and AppLoad from their official repositories, installs missing components, and runs the upstream resource-table builder if needed. During that step, **press Enter at the prompt and unlock the tablet if asked**. Wait until it says the hashtable was rebuilt. Then reDiceable is installed and Xovi is started.

An existing working Xovi or AppLoad is preserved. An incomplete installation stops setup with a repair message instead of overwriting it. Existing Xovi files are backed up privately on the tablet before launcher setup at `/home/root/.local/share/reDiceable-launcher-backups/<timestamp>/`. This can include other apps and requires enough free tablet space for a copy. App and character backups are kept separately by the packaged installer. Native notebooks are not changed or downloaded.

**Xovi temporarily restarts the tablet interface.** Save your work first. This uses the upstream tethered setup: it does not configure boot services or install a triple-tap starter. After a reboot, restart Xovi with:

```powershell
ssh root@10.11.99.1 /home/root/xovi/start
```

To return to stock, reboot the tablet or run `ssh root@10.11.99.1 /home/root/xovi/stock`. See the [Xovi setup and recovery instructions](https://github.com/asivery/rm-xovi-extensions#to-install-xovi) and [AppLoad project](https://github.com/asivery/rm-appload).

## Options and troubleshooting

- **Upgrading with a working reference library:** add `-SkipLibrary` to either command.
- **Download and verify only:** add `-DownloadOnly`. This does not connect to or change a tablet, and needs no Python.
- **Wi-Fi SSH:** add `-Tablet YOUR_TABLET_IP`.
- **Download folder:** add `-WorkDirectory 'C:\path\to\downloads'`. Keep this folder to reuse verified downloads and the Python environment.
- Allow several minutes and at least 500 MB of free laptop space for downloads and library rendering, plus library and backup space on the tablet. Internet is needed for downloads and PyMuPDF.
- If setup fails, read the first error and rerun after correcting it. Do not delete private tablet backups. A checksum failure stops installation; rename the indicated cached file before trying a fresh download.
- If the resource-table builder is interrupted, setup attempts to restart the normal tablet interface. Reboot if necessary, then rerun setup. For an incomplete launcher install, follow upstream recovery instructions.

Downloads are pinned to reDiceable **2.0.0**, Xovi **v19-23052026**, and AppLoad **v0.6.0**. Upstream archives were downloaded and checked; the installers are tested with download verification and simulated SSH installation paths. A fresh launcher installation has not been tested on a factory-clean tablet. The existing app build was tested on the model/firmware above. No third-party binaries are redistributed in this setup ZIP.

The model checks accept the matching SDK/OS number **6.0.112**, which differs from the version displayed in Settings. This corrects the original setup script's assumption that those version numbers were identical.
