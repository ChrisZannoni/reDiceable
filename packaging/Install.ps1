[CmdletBinding()]
param(
    [ValidatePattern('^[A-Za-z0-9_.-]+$')][string]$Tablet = '10.11.99.1',
    [ValidatePattern('^[A-Za-z_][A-Za-z0-9_-]*$')][string]$User = 'root',
    [string]$PackageRoot = $PSScriptRoot,
    [switch]$SkipLibrary,
    [switch]$SkipReload,
    [switch]$VerifyOnly
)
$ErrorActionPreference = 'Stop'
function Invoke-Tool([string]$Name, [string[]]$ToolArgs) {
    if ($Name -eq 'ssh') { $ToolArgs = @($ToolArgs | ForEach-Object { $_.Replace("`r`n", "`n") }) }
    & $Name @ToolArgs
    if ($LASTEXITCODE -ne 0) { throw "$Name failed (exit $LASTEXITCODE). Installation stopped." }
}
$packagePath = [IO.Path]::GetFullPath($PackageRoot)
$manifestPath = Join-Path $packagePath 'package-manifest.json'
if (-not (Test-Path -LiteralPath $manifestPath)) { throw 'Extract the compiled release ZIP, then run its Install.ps1.' }
$package = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
foreach ($entry in $package.files) {
    $file = [IO.Path]::GetFullPath((Join-Path $packagePath $entry.path))
    if (-not $file.StartsWith($packagePath.TrimEnd('\','/') + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) { throw 'Invalid path in package manifest.' }
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Package file missing: $($entry.path)" }
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() -ne $entry.sha256) { throw "Package checksum mismatch: $($entry.path)" }
}
Write-Host "Verified reDiceable $($package.version), source tag $($package.sourceTag)."
if ($VerifyOnly) { return }
Get-Command ssh,scp -ErrorAction Stop | Out-Null
$target = "$User@$Tablet"
if ($package.target.model -eq 'paperpro') {
    $compatibility = @'
set -e
test "$(uname -m)" = aarch64 || { echo 'This package requires an ARM64 Paper Pro.' >&2; exit 1; }
model=$(cat /sys/devices/soc0/machine /sys/firmware/devicetree/base/model /sys/firmware/devicetree/base/compatible 2>/dev/null | tr '\000' ' ' || true)
printf '%s' "$model" | grep -iq ferrari || { echo 'This package is only for Paper Pro (ferrari), not Move or RM2.' >&2; exit 1; }
. /etc/os-release
test "$VERSION_ID" = 6.0.112 || { echo 'This beta requires SDK/OS 6.0.112 (software 3.29.1.0 family).' >&2; exit 1; }
'@
    Invoke-Tool 'ssh' @($target, $compatibility)
}
Invoke-Tool 'ssh' @($target, 'test -x /home/root/xovi/start && test -d /home/root/xovi/exthome/appload')
if (-not $SkipLibrary) {
    Get-Command python -ErrorAction Stop | Out-Null
    Invoke-Tool 'python' @('-c', 'import pymupdf')
    $pageDir = Join-Path $packagePath 'app/rules-pages'
    $columnDir = Join-Path $packagePath 'app/rules-pages-columns'
    $pageCount = @(Get-ChildItem -LiteralPath $pageDir -Filter 'p*.png' -ErrorAction SilentlyContinue).Count
    $columnCount = @(Get-ChildItem -LiteralPath $columnDir -Filter 'p*-c*.png' -ErrorAction SilentlyContinue).Count
    $pageSizeMatches = $false
    $firstPage = Join-Path $pageDir 'p0001.png'
    if (Test-Path -LiteralPath $firstPage) {
        $header = [IO.File]::ReadAllBytes($firstPage)
        if ($header.Length -ge 24) {
            $width = [Net.IPAddress]::NetworkToHostOrder([BitConverter]::ToInt32($header,16))
            $height = [Net.IPAddress]::NetworkToHostOrder([BitConverter]::ToInt32($header,20))
            $pageSizeMatches = $width -eq $package.library.pageWidth -and $height -eq $package.library.pageHeight
        }
    }
    if ($pageCount -ne $package.library.pages -or -not $pageSizeMatches) { Invoke-Tool 'python' @((Join-Path $packagePath 'app/render-rule-pages.py')) }
    if ($columnCount -ne $package.library.columns) { Invoke-Tool 'python' @((Join-Path $packagePath 'app/render-column-pages.py')) }
    if (@(Get-ChildItem -LiteralPath $pageDir -Filter 'p*.png').Count -ne $package.library.pages -or @(Get-ChildItem -LiteralPath $columnDir -Filter 'p*-c*.png').Count -ne $package.library.columns) { throw 'Library rendering is incomplete; installation stopped.' }
}
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backupCommand = @'
set -e
backup=/home/root/.local/share/reDiceable-install-backups/__STAMP__
mkdir -p "$backup/app/native" /home/root/xovi/exthome/appload/diceleaf/native /home/root/apps/diceleaf
for file in resources.rcc manifest.json icon.png; do
 if test -f /home/root/xovi/exthome/appload/diceleaf/$file; then cp -p /home/root/xovi/exthome/appload/diceleaf/$file "$backup/app/$file"; fi
done
for file in libdiceleafnative.so qmldir note-capture; do
 if test -f /home/root/xovi/exthome/appload/diceleaf/native/$file; then cp -p /home/root/xovi/exthome/appload/diceleaf/native/$file "$backup/app/native/$file"; fi
done
if test -d /home/root/.local/share/Diceleaf/Diceleaf; then cp -a /home/root/.local/share/Diceleaf/Diceleaf "$backup/character-data"; fi
'@
Invoke-Tool 'ssh' @($target, $backupCommand.Replace('__STAMP__', $stamp))
foreach ($file in @('resources.rcc','manifest.json','icon.png')) {
    Invoke-Tool 'scp' @('-q', (Join-Path $packagePath "app/$file"), "${target}:/home/root/xovi/exthome/appload/diceleaf/$file.new")
}
foreach ($file in @('libdiceleafnative.so','qmldir')) {
    Invoke-Tool 'scp' @('-q', (Join-Path $packagePath "app/native/$file"), "${target}:/home/root/xovi/exthome/appload/diceleaf/native/$file.new")
}
$captureWorker = Join-Path $packagePath 'app/native/note-capture'
if (Test-Path -LiteralPath $captureWorker) {
    Invoke-Tool 'scp' @('-q', $captureWorker, "${target}:/home/root/xovi/exthome/appload/diceleaf/native/note-capture.new")
}
if (-not $SkipLibrary) {
    Invoke-Tool 'scp' @('-q','-r', $pageDir, $columnDir, "${target}:/home/root/apps/diceleaf/")
}
$activateCommand = @'
set -e
cd /home/root/xovi/exthome/appload/diceleaf
mv resources.rcc.new resources.rcc
mv manifest.json.new manifest.json
mv icon.png.new icon.png
mv native/libdiceleafnative.so.new native/libdiceleafnative.so
mv native/qmldir.new native/qmldir
if test -f native/note-capture.new; then chmod 755 native/note-capture.new; mv native/note-capture.new native/note-capture; fi
'@
Invoke-Tool 'ssh' @($target,$activateCommand)
if (-not $SkipReload) { Invoke-Tool 'ssh' @($target,"systemd-run --unit=rediceable-install-$stamp /home/root/xovi/start") }
Write-Host "Installed reDiceable $($package.version). Open AppLoad -> reDiceable."
Write-Host "Private rollback backup: /home/root/.local/share/reDiceable-install-backups/$stamp"
