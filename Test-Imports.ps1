. "$PSScriptRoot/Lab.ps1"
$id=& $az monitor log-analytics workspace show -g $rg -n $ws --query customerId -o tsv
$fixture=@"
let LabWindows_CL = range i from 1 to 15 step 1
| extend TimeGenerated=now(), EventTime=datetime(2026-01-01T00:00:05Z), Computer="demo", TargetAccount="sample",
    RecordId=iff(i==12,11,i), EventID=iff(i>=14,4720,4625), SourceAddress=iff(i<=6,"192.0.2.1","192.0.2.2"), Origin=case(i in (13,15),"Sample", i==14,"Manual","GuestExport");
"@
foreach($key in 'failures','created') {
 $kql=[IO.File]::ReadAllText("$PSScriptRoot/rules/import-$key.kql")
 $check=if($key -eq 'failures'){'Failures==6 and SourceAddress=="192.0.2.1"'}else{'RecordId==14'}
 $q=$fixture+"`n"+$kql+"`n| summarize Total=count(), Correct=countif($check)"
 $uri="https://api.loganalytics.io/v1/workspaces/$id/query?query="+[uri]::EscapeDataString($q).Replace('(','%28').Replace(')','%29')
 $result=& $az rest --resource https://api.loganalytics.io -u $uri --query 'tables[0].rows[0]' -o json | ConvertFrom-Json
 if (($result -join ',') -ne '1,1') {throw "$key failed"}
 "$key passed"
}
