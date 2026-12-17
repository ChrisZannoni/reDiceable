# Run after Install-With-Xovi-AppLoad.ps1 -DownloadOnly -WorkDirectory build/setup-download-test.
# Replaces SSH/SCP with in-process doubles: never connects to a tablet.
param([ValidateSet('rm2','paperpro')][string]$Model = 'rm2')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$work = Join-Path $root ('build/setup-download-test' + $(if($Model -eq 'paperpro'){'-paperpro'}else{''}))
$prefix = if($Model -eq 'paperpro'){'Install-PaperPro-'}else{'Install-'}
function Assert($Condition, [string]$Message) { if (-not $Condition) { throw $Message } }
function ssh {
    $command = $args[-1]
    $global:setupTest_calls.Add("ssh $command")
    $global:LASTEXITCODE = 0
    if ($command -like '*case*uname*' -and $global:setupTest_rejectDevice) { $global:LASTEXITCODE = 1 }
    if ($command -eq 'test -s /home/root/xovi/exthome/qt-resource-rebuilder/hashtab' -and -not $global:setupTest_hashtable) { $global:LASTEXITCODE = 1 }
    if ($command -eq '/home/root/xovi/rebuild_hashtable') {
        if ($global:setupTest_failRebuild) { $global:LASTEXITCODE = 1 } else { $global:setupTest_hashtable = $true }
    }
}
function scp { $global:setupTest_calls.Add('scp'); $global:LASTEXITCODE = 0 }
foreach ($scenario in @('existing','new-launcher','unsupported-device','failed-rebuild')) {
    $global:setupTest_calls = [Collections.Generic.List[string]]::new()
    $global:setupTest_rejectDevice = $scenario -eq 'unsupported-device'
    $global:setupTest_hashtable = $scenario -eq 'existing'
    $global:setupTest_failRebuild = $scenario -eq 'failed-rebuild'
    $failed = $false
    $previousPath = $env:PATH
    try {
        if ($scenario -eq 'existing') {
            & (Join-Path $root ('installers/' + $prefix + 'Existing-AppLoad.ps1')) -SkipLibrary -WorkDirectory $work
        } else {
            & (Join-Path $root ('installers/' + $prefix + 'With-Xovi-AppLoad.ps1')) -SkipLibrary -WorkDirectory $work
        }
    } catch { $failed = $true; Write-Host $_.Exception.Message }
    Assert ($env:PATH -eq $previousPath) 'PATH must be restored'
    if ($scenario -eq 'unsupported-device') {
        Assert $failed 'Unsupported device must stop setup'
        Assert (-not ($global:setupTest_calls -contains 'scp')) 'Unsupported device must not upload'
    } elseif ($scenario -eq 'failed-rebuild') {
        Assert $failed 'Failed hashtable rebuild must stop setup'
        Assert ($global:setupTest_calls -contains 'ssh systemctl start xochitl') 'Rebuild failure must restart stock UI'
        Assert (-not ($global:setupTest_calls | Where-Object { $_ -like '*rediceable-install-*' })) 'Must not activate app after rebuild failure'
    } else {
        Assert (-not $failed) "$scenario must succeed"
        Assert ([bool]($global:setupTest_calls | Where-Object { $_ -like '*rediceable-install-*' })) 'Must activate installed app'
        if ($scenario -eq 'existing') {
            Assert (-not ($global:setupTest_calls | Where-Object { $_ -like '*tar -xzf*' })) 'Existing launcher must not be replaced'
        } else {
            Assert ($global:setupTest_calls -contains 'ssh /home/root/xovi/rebuild_hashtable') 'New launcher must build resource table'
        }
    }
    Write-Host "PASS: $Model $scenario"
}
# A corrupt download must fail before any connection or extraction.
$bad = Join-Path $root ('build/setup-corrupt-test-' + $Model)
New-Item -ItemType Directory -Force $bad | Out-Null
$profiles = Get-Content (Join-Path $root 'installers/targets.json') -Raw | ConvertFrom-Json
[IO.File]::WriteAllText((Join-Path $bad $profiles.$Model.archive), 'invalid download')
$global:setupTest_calls.Clear()
$failed = $false
try { & (Join-Path $root ('installers/' + $prefix + 'Existing-AppLoad.ps1')) -DownloadOnly -WorkDirectory $bad } catch { $failed = $true; Write-Host $_.Exception.Message }
Assert $failed 'Corrupt download must fail checksum validation'
Assert ($global:setupTest_calls.Count -eq 0) 'Corrupt download must not connect to a tablet'
Write-Host 'PASS: checksum failure stops before connection'

