. "$PSScriptRoot/Lab.ps1"
function New-EntityMap($type,$identifier,$column) {
 @{entityType=$type;fieldMappings=@(@{identifier=$identifier;columnName=$column})}
}
$hostMap=New-EntityMap Host HostName Computer
$accountMap=New-EntityMap Account Name TargetAccount
$definitions=@(
 @{file='role-assignment';id='363282b3-aa3e-4010-9544-ce2b49d070ba';title='Azure role assignment created or updated';tactic='Persistence';technique='T1098';sub='T1098.003';maps=@((New-EntityMap Account FullName Caller),(New-EntityMap IP Address CallerIpAddress),(New-EntityMap AzureResource ResourceId ResourceId))},
 @{file='import-failures';id='6aa41f6c-3480-45e8-b449-633dc4014542';title='Failed Windows logon burst (imported)';tactic='CredentialAccess';technique='T1110';maps=@($hostMap,$accountMap,(New-EntityMap IP Address SourceAddress))},
 @{file='import-created';id='9805a17a-8fe2-4422-b27b-76cdb1890b78';title='Windows account created (imported)';tactic='Persistence';technique='T1136';sub='T1136.001';maps=@($hostMap,$accountMap)}
)
foreach($rule in $definitions) {
 $q=[IO.File]::ReadAllText("$PSScriptRoot/rules/$($rule.file).kql")
 $win=$rule.file -like 'import-*'
 if($win){$q=$q.Replace("LabWindows_CL","LabWindows_CL`n| where ingestion_time() > ago(15m)")}
 $properties=@{
  displayName="Lab - $($rule.title)"
  description=if($win){'On-demand Windows Security import. Compare original event time with ingestion time.'}else{'Check the Azure RBAC caller, target scope and expected administrative changes.'}
  severity=if($win){'Low'}else{'Medium'}
  enabled=$true
  query=$q
  queryFrequency='PT15M'
  queryPeriod=if($win){'PT1H'}else{'PT15M'}
  triggerOperator='GreaterThan'
  triggerThreshold=0
  suppressionDuration='PT1H'
  suppressionEnabled=$false
  tactics=@($rule.tactic)
  techniques=@($rule.technique)
  entityMappings=$rule.maps
  incidentConfiguration=@{createIncident=$true}
 }
 if($rule.sub){$properties.subTechniques=@($rule.sub)}
 Set-LabResource "$root/providers/Microsoft.SecurityInsights/alertRules/$($rule.id)?api-version=2025-10-01-preview" @{kind='Scheduled';properties=$properties}
}
