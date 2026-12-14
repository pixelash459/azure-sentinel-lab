. "$PSScriptRoot/Lab.ps1"
foreach($rule in @(
 @('import-failures','6aa41f6c-3480-45e8-b449-633dc4014542','Failed Windows logon burst','CredentialAccess'),
 @('import-created','9805a17a-8fe2-4422-b27b-76cdb1890b78','Windows account created','Persistence')
)) {
 $q=[IO.File]::ReadAllText("$PSScriptRoot/rules/$($rule[0]).kql")
 $q=$q.Replace("LabWindows_CL","LabWindows_CL`n| where ingestion_time() > ago(15m)")
 Set-LabResource "$root/providers/Microsoft.SecurityInsights/alertRules/$($rule[1])?api-version=2024-03-01" @{
  kind='Scheduled';properties=@{displayName="Lab - $($rule[2]) (imported)";description='On-demand Windows Security export. Check EventTime for the original timestamp.';severity='Low';enabled=$true;query=$q;queryFrequency='PT15M';queryPeriod='PT1H';triggerOperator='GreaterThan';triggerThreshold=0;suppressionDuration='PT1H';suppressionEnabled=$false;tactics=@($rule[3]);incidentConfiguration=@{createIncident=$true}}
 }
}
