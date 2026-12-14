. "$PSScriptRoot/Lab.ps1"
$items=foreach($row in @(
 @('Azure activity by outcome','AzureActivity | where TimeGenerated > ago(24h) | summarize Events=count() by ActivityStatusValue, bin(TimeGenerated, 15m) | render timechart','timechart'),
 @('Role assignment writes (UTC)','AzureActivity | where TimeGenerated > ago(24h) | where OperationNameValue =~ "Microsoft.Authorization/roleAssignments/write" and ActivityStatusValue =~ "Success" | summarize Writes=count(), Latest=max(TimeGenerated) by CorrelationId | project Latest, Writes | order by Latest desc','table'),
 @('Windows batches by origin','LabWindows_CL | where TimeGenerated > ago(24h) | summarize Rows=count(), LatestOriginalEvent=max(EventTime) by Origin, EventID, Imported=TimeGenerated | order by Imported desc','table')
)) {
 @{type=3;name=$row[0];content=@{version='KqlItem/1.0';title=$row[0];query=$row[1];queryType=0;resourceType='microsoft.operationalinsights/workspaces';visualization=$row[2];size=1}}
}
$book=@{version='Notebook/1.0';items=$items;fallbackResourceIds=@($root)}
$scope=$root.Split('/')[0..4] -join '/'
Set-LabResource "$scope/providers/Microsoft.Insights/workbooks/4a003642-1f16-429b-8d02-590e1b70d483?api-version=2022-04-01" @{
 location='uaenorth';kind='shared';properties=@{displayName='Sentinel lab - activity and imports';category='sentinel';sourceId=$root;serializedData=($book|ConvertTo-Json -Depth 10 -Compress)}
}
