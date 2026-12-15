. "$PSScriptRoot/Lab.ps1"
$si="$root/providers/Microsoft.SecurityInsights"
$rules=& $az rest -u "$si/alertRules?api-version=2025-10-01-preview" | ConvertFrom-Json
if($LASTEXITCODE){throw 'Rule read failed'}
$automation=& $az rest -u "$si/automationRules/a1bce004-f744-4911-967e-859aaaf55f14?api-version=2025-09-01" | ConvertFrom-Json
if($LASTEXITCODE){throw 'Automation read failed'}
$me=& $az ad signed-in-user show --query id -o tsv
if(!$me){throw 'Operator lookup failed'}
"MICROSOFT SENTINEL  /  Scheduled analytics"
"Azure Resource Manager  |  $([datetime]::UtcNow.ToString('yyyy-MM-dd HH:mm')) UTC"
foreach($r in $rules.value){
 $p=$r.properties
 if($r.kind -ne 'Scheduled' -or $p.displayName -notlike 'Lab - *'){continue}
 ""
 "$($p.displayName)   [enabled = $($p.enabled)]"
 "  ATT&CK    $($p.tactics)   $($p.techniques)  $($p.subTechniques)"
 foreach($m in $p.entityMappings){
  "  {0,-16} {1,-14} <- {2}" -f $m.entityType,$m.fieldMappings[0].identifier,$m.fieldMappings[0].columnName
 }
}
$a=$automation.properties
$c=$a.triggeringLogic.conditions[0].conditionProperties
$x=$a.actions[0].actionConfiguration
""
"INCIDENT AUTOMATION  /  $($a.displayName)"
"  Enabled       $($a.triggeringLogic.isEnabled)"
"  Trigger       $($a.triggeringLogic.triggersOn) / $($a.triggeringLogic.triggersWhen)"
"  Condition     $($c.propertyName) $($c.operator) '$($c.propertyValues[0])'"
"  Tag           $($x.labels[0].labelName)"
"  Owner matches signed-in operator: $($x.owner.objectId -eq $me)"
