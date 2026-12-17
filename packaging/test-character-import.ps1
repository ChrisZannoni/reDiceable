# Offline tests only. SSH and SCP are mocks; no tablet is accessed.
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$tool=Join-Path $repo 'tools/character-import/Upload-Character.ps1'
$template=Join-Path $repo 'tools/character-import/character-template.json'
$directory=Join-Path $repo ('build/import-tests-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $directory|Out-Null
$global:importTestCalls=[Collections.Generic.List[string]]::new()
$global:importTestPayloads=[Collections.Generic.List[object]]::new()
$global:importTestFailScp=$false
function ssh {$global:importTestCalls.Add('ssh '+[string]$args[-1]);$global:LASTEXITCODE=0}
function scp {
 $global:importTestCalls.Add('scp '+[string]$args[-1])
 $global:importTestPayloads.Add(([IO.File]::ReadAllText([string]$args[-2],[Text.Encoding]::UTF8)|ConvertFrom-Json))
 $global:LASTEXITCODE=0;if($global:importTestFailScp){$global:LASTEXITCODE=1}
}
function Assert($value,$message){if(-not $value){throw $message}}
function Fixture($name,[scriptblock]$change){
 $c=[IO.File]::ReadAllText($template,[Text.Encoding]::UTF8)|ConvertFrom-Json
 & $change $c
 $path=Join-Path $directory ($name+'.json')
 [IO.File]::WriteAllText($path,($c|ConvertTo-Json -Depth 100),(New-Object Text.UTF8Encoding($false)))
 return $path
}
function Reject($name,[scriptblock]$change){$path=Fixture $name $change;$before=$global:importTestCalls.Count;$failed=$false;try{& $tool -File $path -ValidateOnly}catch{$failed=$true};Assert $failed "Expected rejection: $name";Assert ($global:importTestCalls.Count -eq $before) 'Invalid files must not connect'}
& $tool -File $template -ValidateOnly
Assert ($global:importTestCalls.Count -eq 0) 'Validation must be offline'
Reject 'wrong-case-name' {param($c)$v=$c.name;$c.PSObject.Properties.Remove('name');$c|Add-Member Name $v}
Reject 'wrong-case-coins' {param($c)$v=$c.currency.GP;$c.currency.PSObject.Properties.Remove('GP');$c.currency|Add-Member gp $v}
Reject 'fractional-coins' {param($c)$c.currency.GP=137.9}
Reject 'wrong-modifier' {param($c)$c.abilities[0].modifier=7}
Reject 'duplicate-ability' {param($c)$c.abilities[1].name='STR'}
Reject 'missing-skills' {param($c)$c.skills=@()}
Reject 'wrong-skill-ability' {param($c)$c.skills[0].ability='INT'}
Reject 'quoted-number' {param($c)$c.maxHP='10'}
Reject 'string-boolean' {param($c)$c.genericCharacter='true'}
Reject 'wrong-proficiency' {param($c)$c.proficiencyBonus=5}
Reject 'resource-overused' {param($c)$c.resources=@([pscustomobject]@{name='Slots';max=1;used=2;reset='long'})}
Reject 'missing-weapon-data' {param($c)$c.inventory=@([pscustomobject]@{name='Custom blade';qty=1;weight=1;category='Weapon';equipSlot='weapon';equipped=$false})}
Reject 'missing-armor-data' {param($c)$c.inventory=@([pscustomobject]@{name='Armor';qty=1;weight=1;category='Armor';equipSlot='armor';equipped=$false})}
Reject 'bad-damage' {param($c)$c.attacks=@([pscustomobject]@{name='Bad';hit=1;damage='$(run code)';type='force'})}
$override=Fixture 'override' {param($c)$c.proficiencyBonus=3;$c|Add-Member proficiencyOverride $true;$c|Add-Member proficiencyOverrideValue 3}
& $tool -File $override -ValidateOnly
$prepared=Join-Path $directory 'prepared.json';$beforeHash=(Get-FileHash -LiteralPath $template).Hash
& $tool -File $template -PrepareOnly -OutputFile $prepared
Assert ($global:importTestCalls.Count -eq 0) 'Preparation must be offline'
$beforePrepared=(Get-FileHash -LiteralPath $prepared).Hash;$failed=$false;try{& $tool -File $template -PrepareOnly -OutputFile $prepared}catch{$failed=$true}
Assert $failed 'Preparation must not overwrite files';Assert ((Get-FileHash -LiteralPath $prepared).Hash -eq $beforePrepared) 'Prepared file changed'
$hostFailed=$false;try{& $tool -File $template -Tablet '10.11.99.1;bad'}catch{$hostFailed=$true};Assert $hostFailed 'Host injection must fail'
$special=Fixture 'unicode-name' {param($c)$c.name='Rune '+[char]0x00e9+' $(not-executed)';$c.conversionReview=@('Unknown current resource use.');$c|Add-Member characterId '00000000-0000-0000-0000-000000000001'}
& $tool -File $special
& $tool -File $special
Assert ($global:importTestPayloads.Count -eq 2) 'Expected two uploads'
$first=$global:importTestPayloads[0];$second=$global:importTestPayloads[1]
Assert ($first.characterId -ne $second.characterId) 'Each import requires a new ID'
Assert ($first.characterId -ne '00000000-0000-0000-0000-000000000001') 'Source ID must be replaced'
Assert ($first.notes.Contains('IMPORT REVIEW')) 'Review notes must be visible in typed notes'
Assert ($first.name.Contains([char]0x00e9)) 'UTF-8 name lost'
$commands=$global:importTestCalls -join [char]10
Assert (-not $commands.Contains('not-executed')) 'Character data must not enter shell commands'
Assert (-not $commands.Contains('/Diceleaf/character.json')) 'Active save must not be written'
Assert ($commands.Contains('ln ') -and $commands.Contains('sha256sum ')) 'Require atomic no-overwrite commit and hash check'
$callStart=$global:importTestCalls.Count;$global:importTestFailScp=$true;$failed=$false
try{& $tool -File $template}catch{$failed=$true}
Assert $failed 'Failed upload must stop';$newCalls=@($global:importTestCalls|Select-Object -Skip $callStart)
Assert (-not ($newCalls|Where-Object{$_ -like '*ln /*'})) 'Failed SCP must not commit'
Assert ([bool]($newCalls|Where-Object{$_ -like '*rm -f /*.part'})) 'Failed upload temporary file must be cleaned'
Assert ((Get-FileHash -LiteralPath $template).Hash -eq $beforeHash) 'Source template changed'
Write-Host "PASS: $($PSVersionTable.PSVersion) offline validation/preparation, malformed inputs, modifiers/PB, coins/resources, equipment, Unicode, no-overwrite output, new IDs, command isolation, atomic commit and upload-failure cleanup."
