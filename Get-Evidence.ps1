. "$PSScriptRoot/Lab.ps1"
$id=& $az monitor log-analytics workspace show -g $rg -n $ws --query customerId -o tsv
function Get-LabRows($query) {
 $uri="https://api.loganalytics.io/v1/workspaces/$id/query?query="+[uri]::EscapeDataString($query).Replace('(','%28').Replace(')','%29')
 $data=& $az rest --resource https://api.loganalytics.io -u $uri --query 'tables[0].rows' -o json
 if ($LASTEXITCODE) {throw 'Log query failed'}
 return ($data | ConvertFrom-Json)
}
$queries=[ordered]@{
 Activity='AzureActivity | where TimeGenerated > ago(24h) | count'
 Imports='LabWindows_CL | where TimeGenerated > ago(24h) | summarize Records=count() by Origin, EventID | order by EventID asc'
}
$results=[ordered]@{CheckedUtc=[datetime]::UtcNow.ToString('o')}
foreach ($key in $queries.Keys){$results[$key]=@(Get-LabRows $queries[$key])}
foreach ($name in 'role-assignment','import-created','import-failures') {
 $query=[IO.File]::ReadAllText("$PSScriptRoot/rules/$name.kql") -replace '^(AzureActivity|LabWindows_CL)','$1 | where TimeGenerated > ago(24h)'
 $results[$name]=[int](@(Get-LabRows ($query+"`n| count"))[0][0])
}
$si="$root/providers/Microsoft.SecurityInsights"
$results['Rules']=@((& $az rest -u "$si/alertRules?api-version=2024-03-01" --query "value[?kind=='Scheduled'].[properties.displayName,properties.enabled]" | ConvertFrom-Json) | ForEach-Object { [pscustomobject]@{Name=$_[0];Enabled=$_[1]} })
if ($LASTEXITCODE) {throw 'Rule check failed'}
$results['Incidents']=@((& $az rest -u "$si/incidents?api-version=2024-03-01" --query "value[].[properties.title,properties.status,properties.incidentNumber,properties.severity,properties.additionalData.alertsCount]" | ConvertFrom-Json) | Where-Object {$_[0] -like 'Lab -*'} | ForEach-Object { [pscustomobject]@{Title=$_[0];Status=$_[1];Number=$_[2];Severity=$_[3];Alerts=$_[4]} })
if ($LASTEXITCODE) {throw 'Incident check failed'}
$results|ConvertTo-Json -Depth 5
