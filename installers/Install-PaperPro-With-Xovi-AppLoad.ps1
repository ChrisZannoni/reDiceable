[CmdletBinding()]
param(
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_.-]*$')][string]$Tablet = '10.11.99.1',
    [switch]$SkipLibrary,
    [switch]$DownloadOnly,
    [string]$WorkDirectory = (Join-Path $PSScriptRoot 'downloads')
)
& (Join-Path $PSScriptRoot 'Setup.Common.ps1') -InstallLauncher -Model paperpro -Tablet $Tablet -SkipLibrary:$SkipLibrary -DownloadOnly:$DownloadOnly -WorkDirectory $WorkDirectory
