# Shared implementation. Run one of the two Install-*.ps1 entry points.
[CmdletBinding()]
param(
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
$archive = Join-Path $work 'reDiceable-1.4.1.zip'
Get-VerifiedDownload 'https://github.com/ChrisZannoni/reDiceable/raw/v1.4.1/dist/reDiceable-1.4.1.zip' $archive 'b7409c45b308b77a0378f5372349dd679ab0f47e5738c691e1edc32dcf362b04'
Expand-Archive -LiteralPath $archive -DestinationPath $work -Force
$package = Join-Path $work 'reDiceable-1.4.1'
$installer = Join-Path $package 'Install.ps1'
& $installer -VerifyOnly
if ($InstallLauncher) {
    Get-VerifiedDownload 'https://github.com/asivery/rm-xovi-extensions/releases/download/v19-23052026/xovi-arm32.tar.gz' (Join-Path $work 'xovi-arm32.tar.gz') '9aa00537ad41e9be0c3151992bfc25106465318cf5bb4c41cf59b3ddd4866377'
    Get-VerifiedDownload 'https://github.com/asivery/rm-appload/releases/download/v0.6.0/appload-arm32.tar.gz' (Join-Path $work 'appload-arm32.tar.gz') '25aa54735742ea63c0a043cba5496987dd4ca742d8b3fc26a21b7368372bf44f'
}
if ($DownloadOnly) { Write-Host "Downloads and package checks passed. No tablet connection or changes. Files: $work"; return }
Get-Command ssh,scp -ErrorAction Stop | Out-Null
$target = "root@$Tablet"
# No mutation until device and installed launcher compatibility have been checked.
$preflight = @'
set -e
case "$(uname -m)" in armv7l) ;; *) echo 'Only ARM32 reMarkable 2 is supported.' >&2; exit 1;; esac
model=$(cat /sys/devices/soc0/machine 2>/dev/null || true)
if ! printf '%s' "$model" | grep -Eq 'reMarkable[[:space:]]*2'; then
 model=$(tr -d '\000' < /sys/firmware/devicetree/base/model 2>/dev/null || true)
fi
printf '%s' "$model" | grep -Eq 'reMarkable[[:space:]]*2' || { echo 'Cannot verify reMarkable 2 model.' >&2; exit 1; }
. /etc/os-release
test "$VERSION_ID" = '3.29.2.1' || { echo 'This installer supports tested software 3.29.2.1 only.' >&2; exit 1; }
test -x /usr/bin/xochitl
if test -e /home/root/xovi; then
 test -x /home/root/xovi/start && test -f /home/root/xovi/xovi.so && test -f /home/root/xovi/extensions.d/qt-resource-rebuilder.so || { echo 'Existing Xovi is incomplete. Repair it using upstream instructions first.' >&2; exit 1; }
fi
echo 'Tablet compatibility checks passed.'
'@
Invoke-Checked 'ssh' @($target, $preflight)
if (-not $InstallLauncher) {
    Invoke-Checked 'ssh' @($target, 'test -x /home/root/xovi/start && test -f /home/root/xovi/extensions.d/appload.so && test -d /home/root/xovi/exthome/appload/shims && test -s /home/root/xovi/exthome/qt-resource-rebuilder/hashtab || { echo "Xovi/AppLoad is not ready. Use Install-With-Xovi-AppLoad.ps1." >&2; exit 1; }')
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
        Invoke-Checked 'scp' @('-q',(Join-Path $work 'xovi-arm32.tar.gz'),(Join-Path $work 'appload-arm32.tar.gz'),"${target}:$stage/")
        $setup = @'
set -e
stage=__STAGE__
backup=/home/root/.local/share/reDiceable-launcher-backups/__STAMP__
mkdir -p "$backup"
if test -d /home/root/xovi; then cp -a /home/root/xovi "$backup/xovi"; fi
# A working Xovi and a working AppLoad are never replaced.
if ! test -d /home/root/xovi; then tar -xzf "$stage/xovi-arm32.tar.gz" -C /home/root; fi
if ! test -f /home/root/xovi/extensions.d/appload.so; then
 mkdir -p "$stage/appload" /home/root/xovi/exthome/appload
 tar -xzf "$stage/appload-arm32.tar.gz" -C "$stage/appload"
 cp -a "$stage/appload/shims" /home/root/xovi/exthome/appload/
 cp "$stage/appload/appload.so" /home/root/xovi/extensions.d/appload.so
fi
test -f /home/root/xovi/exthome/appload/shims/qtfb-shim.so || { echo 'Existing AppLoad shims are missing. Repair AppLoad first.' >&2; exit 1; }
echo "Launcher backup: $backup"
'@
        Invoke-Checked 'ssh' @($target, $setup.Replace('__STAGE__',$stage).Replace('__STAMP__',$stamp))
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
