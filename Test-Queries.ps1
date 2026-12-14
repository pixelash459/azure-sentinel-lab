$ErrorActionPreference='Stop'
$az=(Get-Command az.cmd -ErrorAction SilentlyContinue).Source
if (!$az) { $az='C:\Program Files\Microsoft SDKs\Azure\CLI2\wbin\az.cmd' }
$id=& $az monitor log-analytics workspace show -g rg-sentinel-lab -n law-sentinel-pixelash459 --query customerId -o tsv
if (!$id) { throw "Workspace unavailable" }
$fixtures=@{
 'role-assignment'='let AzureActivity=datatable(ActivityStatusValue:string,OperationNameValue:string)["Success","Microsoft.Authorization/roleAssignments/write","Failed","Microsoft.Authorization/roleAssignments/write","Success","other"] | extend TimeGenerated=now(),Caller=ActivityStatusValue,CallerIpAddress="192.0.2.1",ResourceId=OperationNameValue,CorrelationId="test";'
 'failed-logons'='let SecurityEvent=range i from 1 to 11 step 1 | extend EventID=4625,IpAddress=iff(i<=6,"192.0.2.1","192.0.2.2"),Computer="lab",TimeGenerated=now(),TargetUserName="test";'
 'account-created'='let SecurityEvent=datatable(EventID:int)[4720,4624] | extend TimeGenerated=now(),Computer="lab",SubjectUserName="operator",TargetUserName="test";'
}
foreach ($name in $fixtures.Keys) {
 $q=$fixtures[$name] + "`n" + (Get-Content "$PSScriptRoot/rules/$name.kql" -Raw) + "`n| count"
 $uri="https://api.loganalytics.io/v1/workspaces/$id/query?query="+[uri]::EscapeDataString($q).Replace('(','%28').Replace(')','%29')
 $result=& $az rest --resource https://api.loganalytics.io -u $uri --query 'tables[0].rows[0][0]' -o tsv
 if ($LASTEXITCODE -ne 0 -or $result -ne '1') { throw "$name expected one match, got $result" }
 Write-Output "$name passed"
}
