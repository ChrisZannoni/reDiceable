# Shared implementation. Run the Install-*.ps1 entry point for your model.
[CmdletBinding()]
param(
    [ValidateSet('rm2','paperpro')][string]$Model = 'rm2',
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_.-]*$')][string]$Tablet = '10.11.99.1',
    [switch]$InstallLauncher,
    [switch]$SkipLibrary,
    [switch]$DownloadOnly,
    [string]$WorkDirectory = (Join-Path $PSScriptRoot 'downloads')
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
function Invoke-Checked([string]$Command, [string[]]$Arguments) {
    if ($Command -eq 'ssh') { $Arguments = @($Arguments | ForEach-Object { $_.Replace("`r`n", "`n") }) }
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Command failed (exit $LASTEXITCODE). Setup stopped." }
}
function Get-VerifiedDownload([string]$Url, [string]$File, [string]$Sha256) {
    if (Test-Path -LiteralPath $File) {
        if ((Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash.ToLowerInvariant() -eq $Sha256) { return }
        throw "Checksum mismatch in cached file $File. Rename that file and rerun to download a fresh copy."
    }
    Write-Host "Downloading $Url"
    Invoke-WebRequest -Uri $Url -OutFile "$File.partial" -UseBasicParsing
    if ((Get-FileHash -LiteralPath "$File.partial" -Algorithm SHA256).Hash.ToLowerInvariant() -ne $Sha256) { throw "Download checksum mismatch: $Url. Setup stopped." }
    Move-Item -LiteralPath "$File.partial" -Destination $File
}
New-Item -ItemType Directory -Force -Path $WorkDirectory | Out-Null
$work = (Resolve-Path -LiteralPath $WorkDirectory).Path
$profiles = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'targets.json') -Raw | ConvertFrom-Json
$profile = $profiles.$Model
$archive = Join-Path $work $profile.archive
Get-VerifiedDownload $profile.url $archive $profile.sha256
Expand-Archive -LiteralPath $archive -DestinationPath $work -Force
$package = Join-Path $work $profile.folder
$installer = Join-Path $package 'Install.ps1'
& $installer -VerifyOnly
if ($InstallLauncher) {
    Get-VerifiedDownload $profile.xovi.url (Join-Path $work $profile.xovi.file) $profile.xovi.sha256
    Get-VerifiedDownload $profile.appload.url (Join-Path $work $profile.appload.file) $profile.appload.sha256
}
if ($DownloadOnly) { Write-Host "Downloads and package checks passed. No tablet connection or changes. Files: $work"; return }
Get-Command ssh,scp -ErrorAction Stop | Out-Null
$target = "root@$Tablet"
# No mutation until device and installed launcher compatibility have been checked.
$preflight = @'
set -e
case "$(uname -m)" in __CPU__) ;; *) echo 'Wrong CPU architecture for selected model.' >&2; exit 1;; esac
model=$(cat /sys/devices/soc0/machine /sys/firmware/devicetree/base/model /sys/firmware/devicetree/base/compatible 2>/dev/null | tr '\000' ' ' || true)
printf '%s' "$model" | grep -Eiq '__MACHINE__' || { echo 'Wrong tablet model for selected installer.' >&2; exit 1; }
. /etc/os-release
# The OS/SDK number differs from the version displayed in Settings.
case "$VERSION_ID" in __OS__) ;; *) echo 'Unsupported OS version for selected package. See the installation guide.' >&2; exit 1;; esac
test -x /usr/bin/xochitl
if test -e /home/root/xovi; then
 test -x /home/root/xovi/start && test -f /home/root/xovi/xovi.so && test -f /home/root/xovi/extensions.d/qt-resource-rebuilder.so || { echo 'Existing Xovi is incomplete. Repair it using upstream instructions first.' >&2; exit 1; }
fi
echo 'Tablet compatibility checks passed.'
'@
Invoke-Checked 'ssh' @($target, $preflight.Replace('__CPU__',$profile.cpu).Replace('__MACHINE__',$profile.machinePattern).Replace('__OS__',$profile.osPattern))
if (-not $InstallLauncher) {
    Invoke-Checked 'ssh' @($target, 'test -x /home/root/xovi/start && test -f /home/root/xovi/extensions.d/appload.so && test -d /home/root/xovi/exthome/appload/shims && test -s /home/root/xovi/exthome/qt-resource-rebuilder/hashtab || { echo "Xovi/AppLoad is not ready. Use the With-Xovi-AppLoad script for your model." >&2; exit 1; }')
}
# Use a private Python environment instead of changing global Python packages.
$oldPath = $env:PATH
try {
    if (-not $SkipLibrary) {
        Get-Command python -ErrorAction Stop | Out-Null
        $venv = Join-Path $work 'library-python'
        if (-not (Test-Path -LiteralPath (Join-Path $venv 'Scripts/python.exe'))) { Invoke-Checked 'python' @('-m','venv',$venv) }
        $python = Join-Path $venv 'Scripts/python.exe'
        & $python -c "import importlib.util,sys; sys.exit(0 if importlib.util.find_spec('pymupdf') else 1)"
        if ($LASTEXITCODE -ne 0) { Invoke-Checked $python @('-m','pip','install','PyMuPDF>=1.24,<2') }
        $env:PATH = (Join-Path $venv 'Scripts') + ';' + $oldPath
    } else {
        Invoke-Checked 'ssh' @($target, 'test -s /home/root/apps/diceleaf/rules-pages/p0001.png && test -d /home/root/apps/diceleaf/rules-pages-columns || { echo "No existing library. Rerun without -SkipLibrary." >&2; exit 1; }')
    }
    if ($InstallLauncher) {
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $stage = "/home/root/.local/share/reDiceable-setup/$stamp"
        Invoke-Checked 'ssh' @($target, "mkdir -p $stage")
        Invoke-Checked 'scp' @('-q',(Join-Path $work $profile.xovi.file),(Join-Path $work $profile.appload.file),"${target}:$stage/")
        $setup = @'
set -e
stage=__STAGE__
backup=/home/root/.local/share/reDiceable-launcher-backups/__STAMP__
mkdir -p "$backup"
if test -d /home/root/xovi; then cp -a /home/root/xovi "$backup/xovi"; fi
# A working Xovi and a working AppLoad are never replaced.
if ! test -d /home/root/xovi; then tar -xzf "$stage/__XOVI_ARCHIVE__" -C /home/root; fi
if ! test -f /home/root/xovi/extensions.d/appload.so; then
 mkdir -p "$stage/appload" /home/root/xovi/exthome/appload
 tar -xzf "$stage/__APPLOAD_ARCHIVE__" -C "$stage/appload"
 cp -a "$stage/appload/shims" /home/root/xovi/exthome/appload/
 cp "$stage/appload/appload.so" /home/root/xovi/extensions.d/appload.so
fi
test -f /home/root/xovi/exthome/appload/shims/qtfb-shim.so || { echo 'Existing AppLoad shims are missing. Repair AppLoad first.' >&2; exit 1; }
echo "Launcher backup: $backup"
'@
        Invoke-Checked 'ssh' @($target, $setup.Replace('__STAGE__',$stage).Replace('__STAMP__',$stamp).Replace('__XOVI_ARCHIVE__',$profile.xovi.file).Replace('__APPLOAD_ARCHIVE__',$profile.appload.file))
        # Upstream rebuild_hashtable is interactive and may ask for tablet unlock.
        & ssh $target 'test -s /home/root/xovi/exthome/qt-resource-rebuilder/hashtab'
        if ($LASTEXITCODE -ne 0) {
            Write-Host 'Resource table setup: press Enter at the upstream prompt; unlock the tablet if asked. Wait for Hashtable rebuilt.'
            try { Invoke-Checked 'ssh' @('-t',$target,'/home/root/xovi/rebuild_hashtable') }
            finally { & ssh $target 'systemctl start xochitl' }
            Invoke-Checked 'ssh' @($target, 'test -s /home/root/xovi/exthome/qt-resource-rebuilder/hashtab')
        }
    }
    & $installer -Tablet $Tablet -SkipLibrary:$SkipLibrary
    Write-Host 'Setup complete. Open AppLoad -> reDiceable. After a reboot, start Xovi again over SSH.'
} finally { $env:PATH = $oldPath }
