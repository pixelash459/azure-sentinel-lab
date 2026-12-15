. "$PSScriptRoot/Lab.ps1"
$operator=& $az ad signed-in-user show --query id -o tsv
if(!$operator){throw 'Sign in as the lab operator'}
$condition=@{conditionType='Property';conditionProperties=@{propertyName='IncidentTitle';operator='StartsWith';propertyValues=@('Lab - ')}}
$changes=@{owner=@{objectId=$operator;ownerType='User'};labels=@(@{labelName='sentinel-lab';labelType='User'})}
Set-LabResource "$root/providers/Microsoft.SecurityInsights/automationRules/a1bce004-f744-4911-967e-859aaaf55f14?api-version=2025-09-01" @{
 properties=@{
  displayName='Route new lab incidents to the lab operator'
  order=1
  triggeringLogic=@{isEnabled=$true;triggersOn='Incidents';triggersWhen='Created';conditions=@($condition)}
  actions=@(@{order=1;actionType='ModifyProperties';actionConfiguration=$changes})
 }
}
