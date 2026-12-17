# Adds a new archive entry, preserving the active save and all existing characters.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][string]$File,
 [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_.-]*$')][string]$Tablet='10.11.99.1',
 [ValidatePattern('^[A-Za-z_][A-Za-z0-9_-]*$')][string]$User='root',
 [switch]$ValidateOnly,[switch]$PrepareOnly,[string]$OutputFile
)
$ErrorActionPreference='Stop'
function Object($v,$label,$keys=@()){if($null -eq $v -or $v -isnot [PSCustomObject]){throw "$label must be a JSON object."};foreach($key in $keys){if($v.PSObject.Properties.Name -cnotcontains $key){throw "$label requires the exact JSON key $key."}}}
function Number($v,$label,$min,$max,$whole=$true){
 if($null -eq $v -or $v -is [string] -or $v -is [bool] -or $v -isnot [ValueType]){throw "$label must be a JSON number."}
 $n=[double]$v
 if([double]::IsNaN($n) -or [double]::IsInfinity($n) -or $n -lt $min -or $n -gt $max -or ($whole -and $n -ne [math]::Truncate($n))){throw "$label must be between $min and $max."}
}
function Text($v,$label,$max=16000,$empty=$true){if($v -isnot [string] -or $v.Length -gt $max -or (-not $empty -and [string]::IsNullOrWhiteSpace($v))){throw "$label must be text (maximum $max characters)."}}
function Bool($v,$label){if($v -isnot [bool]){throw "$label must be true or false."}}
function List($v,$label,$max=1000){if($null -eq $v -or $v -isnot [Array] -or $v.Count -gt $max){throw "$label must be a JSON array (maximum $max entries)."}}
function Dice($v,$label){Text $v $label 100;$e=$v -replace '\s','';if($e -and $e -notmatch '^[+-]?(?:[1-9][0-9]?d(?:4|6|8|10|12|20|100)|[0-9]{1,4})(?:[+-](?:[1-9][0-9]?d(?:4|6|8|10|12|20|100)|[0-9]{1,4}))*$'){throw "$label must be dice/numbers such as 1d8+1 or 2d4."}}
function SetField($o,$key,$v){$o|Add-Member -MemberType NoteProperty -Name $key -Value $v -Force}
function Run($command,[string[]]$arguments){
 if($command -eq 'ssh'){$arguments=@($arguments|ForEach-Object{$_.Replace([string][char]13,'')})}
 & $command @arguments
 if($LASTEXITCODE -ne 0){throw "$command failed (exit $LASTEXITCODE). No existing character was replaced."}
}
function WriteNew($path,$text){$stream=[IO.File]::Open($path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None);try{$bytes=(New-Object Text.UTF8Encoding($false)).GetBytes($text);$stream.Write($bytes,0,$bytes.Length)}finally{$stream.Dispose()}}
if($ValidateOnly -and $PrepareOnly){throw 'Choose ValidateOnly or PrepareOnly.'}
if($PrepareOnly -and -not $OutputFile){throw 'PrepareOnly requires OutputFile (a new filename).'}
if($OutputFile -and -not $PrepareOnly){throw 'OutputFile is only used with PrepareOnly.'}
$source=Get-Item -LiteralPath $File
if($source.PSIsContainer -or $source.Length -gt 4MB){throw 'Choose a JSON file smaller than 4 MB.'}
$c=[IO.File]::ReadAllText($source.FullName,[Text.Encoding]::UTF8)|ConvertFrom-Json -ErrorAction Stop
Object $c 'Character' @('importFormat','importSource','conversionReview','name','className','classLevel','level','genericCharacter','species','background','maxHP','hp','tempHP','armorClass','initiative','speed','proficiencyBonus','abilities','skills','inventory','spells','resources','attacks','currency','armorTraining','features','featureDetails','backgroundDetails','proficiencies','notes','spellcastingSettings','conditions','activeConditions')
if($c.importFormat -ne 'rediceable-character-v1'){throw 'Expected importFormat rediceable-character-v1. Use the supplied prompt and template.'}
foreach($k in @('name','className','classLevel')){Text $c.$k $k $(if($k -eq 'classLevel'){200}else{100}) $false}
foreach($k in @('species','background','importSource')){Text $c.$k $k 200}
Bool $c.genericCharacter 'genericCharacter';if(-not $c.genericCharacter){throw 'Converted characters require genericCharacter true.'}
Number $c.level 'level' 1 20;Number $c.maxHP 'maxHP' 1 10000;Number $c.hp 'hp' 0 $c.maxHP;Number $c.tempHP 'tempHP' 0 10000
Number $c.armorClass 'armorClass' 0 99;Number $c.initiative 'initiative' -99 99;Number $c.speed 'speed' 0 1000;Number $c.proficiencyBonus 'proficiencyBonus' 0 20
$pb=2+[math]::Floor(([double]$c.level-1)/4)
if($null -ne $c.proficiencyOverride){Bool $c.proficiencyOverride 'proficiencyOverride'}
if($c.proficiencyOverride){Number $c.proficiencyOverrideValue 'proficiencyOverrideValue' 0 20;$pb=$c.proficiencyOverrideValue}
if($c.proficiencyBonus -ne $pb){throw 'Proficiency bonus does not match level or the explicit override.'}
$abilities=@('STR','DEX','CON','INT','WIS','CHA');List $c.abilities 'abilities' 6
if($c.abilities.Count -ne 6){throw 'Include all six abilities exactly once.'}
$seen=@{}
foreach($a in $c.abilities){Object $a 'Ability' @('name','score','modifier','save','saveProficient');if($abilities -cnotcontains $a.name -or $seen.ContainsKey($a.name)){throw 'Unknown or duplicate ability.'};$seen[$a.name]=$true;Number $a.score 'Ability score' 1 30;Number $a.modifier 'Modifier' -5 10;if($a.modifier -ne [math]::Floor(([double]$a.score-10)/2)){throw "Incorrect modifier for $($a.name)."};Number $a.save 'Base saving throw' -99 99;Bool $a.saveProficient 'Save proficiency'}
$skills=@{Acrobatics='DEX';'Animal Handling'='WIS';Arcana='INT';Athletics='STR';Deception='CHA';History='INT';Insight='WIS';Intimidation='CHA';Investigation='INT';Medicine='WIS';Nature='INT';Perception='WIS';Performance='CHA';Persuasion='CHA';Religion='INT';'Sleight of Hand'='DEX';Stealth='DEX';Survival='WIS'}
List $c.skills 'skills' 18;if($c.skills.Count -ne 18){throw 'Include all eighteen skills exactly once.'};$seen=@{}
foreach($s in $c.skills){Object $s 'Skill' @('name','ability','bonus','proficiencyRank');if($skills.Keys -cnotcontains $s.name -or $seen.ContainsKey($s.name) -or $s.ability -cne $skills[$s.name]){throw 'Unknown/duplicate skill or wrong governing ability.'};$seen[$s.name]=$true;Number $s.bonus 'Skill bonus' -99 99;Number $s.proficiencyRank 'Skill rank' 0 2}
Object $c.currency 'currency' @('CP','SP','EP','GP','PP');foreach($k in @('CP','SP','EP','GP','PP')){Number $c.currency.$k $k 0 1000000000}
Object $c.armorTraining 'armorTraining' @('light','medium','heavy','shield');foreach($k in @('light','medium','heavy','shield')){Bool $c.armorTraining.$k "Training $k"}
foreach($k in @('inventory','spells','resources','attacks','features','conditions','activeConditions')){List $c.$k $k}
foreach($i in $c.inventory){
 Object $i 'Inventory item' @('name','qty','weight','category','equipSlot','equipped');Text $i.name 'Item name' 200 $false;Number $i.qty 'Quantity' 0 100000;Number $i.weight 'Per-unit weight' 0 100000 $false;Text $i.category 'Category' 100
 if(@('gear','armor','shield','weapon') -cnotcontains $i.equipSlot){throw 'Unknown inventory equipSlot.'};Bool $i.equipped 'Equipped';if($i.equipped -and $i.qty -eq 0){throw 'Zero-quantity items cannot be equipped.'}
 if($i.equipSlot -eq 'armor'){Object $i 'Armor' @('armorBase','armorDexCap','armorCategory');Number $i.armorBase 'Armor base' 0 99;Number $i.armorDexCap 'Armor DEX cap' -1 99;if(@('light','medium','heavy') -cnotcontains $i.armorCategory){throw 'Armor category must be light, medium or heavy.'}}
 if($i.equipSlot -eq 'weapon'){Object $i 'Weapon' @('attackAbility','proficient','attackBonus','damageDice','damageAbility','damageBonus','damageType');foreach($k in @('attackBonus','damageBonus')){Number $i.$k $k -99 99};foreach($k in @('proficient','damageAbility')){Bool $i.$k $k};Dice $i.damageDice 'Weapon damage';Text $i.damageType 'Weapon damage type' 100 $false;if($abilities -cnotcontains $i.attackAbility){throw 'Weapon needs an attack ability.'}}
 foreach($k in @('cost','description')){if($null -ne $i.$k){Text $i.$k $k}}
 foreach($k in @('damageDice','extraDamage')){if($null -ne $i.$k){Dice $i.$k $k}}
 foreach($k in @('attackBonus','damageBonus','acBonus','armorBase','armorDexCap')){if($null -ne $i.$k){Number $i.$k $k -99 99}}
 foreach($k in @('proficient','damageAbility')){if($null -ne $i.$k){Bool $i.$k $k}}
 if($null -ne $i.attackAbility -and $abilities -cnotcontains $i.attackAbility){throw 'Unknown weapon attack ability.'}
 if($null -ne $i.spellBonus){Object $i.spellBonus 'Magic item bonuses';if($null -ne $i.spellBonus.attuned){Bool $i.spellBonus.attuned 'Attuned'}}
}
foreach($s in $c.spells){Object $s 'Spell' @('name','level','time','range','duration','source','casting','concentration');Text $s.name 'Spell name' 200 $false;Number $s.level 'Spell level' 0 9;foreach($k in @('time','range','duration','source')){Text $s.$k "Spell $k" 200};if(@('atwill','manual','resource','pact','free-or-pact') -cnotcontains $s.casting){throw 'Unknown spell casting mode.'};Bool $s.concentration 'Concentration';if($null -ne $s.prepared){Bool $s.prepared 'Prepared'}}
foreach($r in $c.resources){Object $r 'Resource' @('name','max','used','reset');Text $r.name 'Resource name' 200 $false;Number $r.max 'Resource maximum' 0 100000;Number $r.used 'Resource used' 0 $r.max;if(@('short','long','dawn','manual') -cnotcontains $r.reset){throw 'Unknown resource reset.'}}
foreach($a in $c.attacks){Object $a 'Attack' @('name','hit','damage','type');Text $a.name 'Attack name' 200 $false;Number $a.hit 'Attack bonus' -99 99;Dice $a.damage 'Attack damage';Text $a.type 'Damage type' 100;if($null -ne $a.extraDamage){Dice $a.extraDamage 'Extra damage'}}
foreach($f in $c.features){Text $f 'Feature name' 200 $false}
foreach($k in @('featureDetails','backgroundDetails','proficiencies')){Object $c.$k $k}
Object $c.proficiencies 'proficiencies' @('weapons','tools','languages');foreach($k in @('weapons','tools','languages')){Text $c.proficiencies.$k "Proficiency $k"}
Text $c.notes 'notes' 200000;List $c.conversionReview 'conversionReview' 200;foreach($n in $c.conversionReview){Text $n 'Review note'}
Object $c.spellcastingSettings 'spellcastingSettings' @('ability','className','attackOverride','dcOverride');$sc=$c.spellcastingSettings
if(@('AUTO','NONE','STR','DEX','CON','INT','WIS','CHA') -cnotcontains $sc.ability){throw 'Unknown spellcasting ability.'}
Text $sc.className 'Spellcasting class' 100 $false;foreach($k in @('attackOverride','dcOverride')){Bool $sc.$k $k}
foreach($k in @('attackAdjustment','dcAdjustment','attackValue','dcValue')){if($null -ne $sc.$k){Number $sc.$k $k -99 99}}
if($sc.attackOverride -and $null -eq $sc.attackValue){throw 'Attack override needs attackValue.'};if($sc.dcOverride -and $null -eq $sc.dcValue){throw 'DC override needs dcValue.'}
if($null -ne $c.hitDice){List $c.hitDice 'hitDice' 20;foreach($pool in $c.hitDice){Object $pool 'Hit-dice pool';if(@(4,6,8,10,12) -notcontains $pool.die){throw 'Unsupported hit die.'};Number $pool.total 'Total hit dice' 1 20;Number $pool.used 'Used hit dice' 0 $pool.total}}
foreach($condition in @($c.conditions)+@($c.activeConditions)){Text $condition 'Condition name' 100 $false}
foreach($key in @('proficiencyOverride','proficiencyOverrideValue','exhaustion','acAdjustment','abilitySaveAdjustment','hitDiceAutomatic','hitDiceNeedsReview')){foreach($property in $c.PSObject.Properties.Name){if($property -ieq $key -and $property -cne $key){throw "Use the exact JSON key $key."}}}
foreach($key in @('exhaustion','acAdjustment','abilitySaveAdjustment')){if($null -ne $c.$key){Number $c.$key $key $(if($key -eq 'exhaustion'){0}else{-99}) $(if($key -eq 'exhaustion'){6}else{99})}}
if($null -ne $c.typedNotesPages){List $c.typedNotesPages 'typedNotesPages';foreach($page in $c.typedNotesPages){Object $page 'Typed page' @('title','text');Text $page.title 'Typed page title' 100;Text $page.text 'Typed page text' 200000}}
Write-Host ("Validated {0}: {1}; {2} items, {3} spells." -f $c.name,$c.classLevel,$c.inventory.Count,$c.spells.Count)
foreach($n in $c.conversionReview){Write-Host ("Review: {0}" -f $n)}
if($ValidateOnly){return}
$id=[guid]::NewGuid().ToString('D');SetField $c 'characterId' $id
SetField $c 'equipmentVersion' 1;SetField $c 'equipmentRulesVersion' 3;SetField $c 'profileReferenceVersion' 1;SetField $c 'log' 'Imported character. Review against the source sheet.'
SetField $c 'turn' ([PSCustomObject]@{number=1;actionUsed=$false;bonusUsed=$false;reactionUsed=$false;lightTriggered=$false;lightExtraUsed=$false;flameActive=$false})
foreach($k in @('lastRoll','spellMigrationPreviousPB','itemACBonus','itemSaveBonus')){$c.PSObject.Properties.Remove($k)}
if($c.conversionReview.Count){$review='IMPORT REVIEW'+[char]10+(($c.conversionReview|ForEach-Object{'- '+$_}) -join [char]10);SetField $c 'notes' (($c.notes+[char]10+[char]10+$review).Trim());if($c.typedNotesPages -and $c.typedNotesPages.Count){SetField $c.typedNotesPages[0] 'text' (($c.typedNotesPages[0].text+[char]10+[char]10+$review).Trim())}}
Text $c.notes 'Combined notes/review' 200000
$json=($c|ConvertTo-Json -Depth 100)+[char]10
if($PrepareOnly){WriteNew ([IO.Path]::GetFullPath($OutputFile)) $json;Write-Host "Prepared $OutputFile. Nothing uploaded.";return}
Get-Command ssh,scp -ErrorAction Stop|Out-Null
$target="$User@$Tablet";$directory='/home/root/.local/share/Diceleaf/Diceleaf/characters';$temporary="$directory/.upload-$id.part";$destination="$directory/$id.json"
$localDirectory=Join-Path ([IO.Path]::GetTempPath()) ('rediceable-import-'+$id);New-Item -ItemType Directory -Path $localDirectory|Out-Null;$localFile=Join-Path $localDirectory 'character.json';$uploaded=$false
try{
 WriteNew $localFile $json;$hash=(Get-FileHash -LiteralPath $localFile -Algorithm SHA256).Hash.ToLowerInvariant()
 $preflight=@('set -e','case "$(uname -m)" in armv7l|aarch64) ;; *) echo "Expected reMarkable 2 or Paper Pro." >&2; exit 1;; esac','test -f /home/root/xovi/exthome/appload/diceleaf/manifest.json || { echo "Install reDiceable and open it once first." >&2; exit 1; }','mkdir -p /home/root/.local/share/Diceleaf/Diceleaf/characters') -join [char]10
 Run 'ssh' @('-o','ConnectTimeout=10',$target,$preflight)
 $uploaded=$true;Run 'scp' @('-o','ConnectTimeout=10','-q',$localFile,"${target}:$temporary")
 $activate=@('set -e','actual=$(sha256sum __TEMP__)','actual=${actual%% *}','test "$actual" = "__HASH__" || { echo "Upload checksum mismatch." >&2; exit 1; }','chmod 600 __TEMP__','# Hard-link creation is atomic and cannot overwrite an existing character.','ln __TEMP__ __FINAL__','rm __TEMP__') -join [char]10
 Run 'ssh' @('-o','ConnectTimeout=10',$target,$activate.Replace('__TEMP__',$temporary).Replace('__FINAL__',$destination).Replace('__HASH__',$hash));$uploaded=$false
 Write-Host 'Added a NEW character. Existing character files and the active save were unchanged.'
 Write-Host 'Close and reopen reDiceable, then Characters -> select the imported character.'
}finally{
 if($uploaded){& ssh -o ConnectTimeout=5 $target "rm -f $temporary" 2>$null|Out-Null}
 if(Test-Path -LiteralPath $localFile){Remove-Item -LiteralPath $localFile -Force}
 if(Test-Path -LiteralPath $localDirectory){Remove-Item -LiteralPath $localDirectory -Force}
}
