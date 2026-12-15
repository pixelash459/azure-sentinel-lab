param([string]$Path,[switch]$Sample,[switch]$Manual,[switch]$ValidateOnly)
$ErrorActionPreference='Stop'
$now=[datetime]::UtcNow
if ($Sample) {
 $events=1..7 | ForEach-Object { [pscustomobject]@{Computer='demo';RecordId=$_;EventID=if($_ -eq 7){4720}else{4625};SourceAddress='192.0.2.1';TargetAccount='example';EventTime=$now.ToString('o')} }
} else {
 if (!$Path) {throw 'Supply the exported CSV path or use -Sample'}
 $events=@(Import-Csv -LiteralPath $Path)
 if (!$events.Count -or $events.Count -gt 500) {throw 'Expected 1 to 500 records'}
}
$rows=@(foreach($e in $events) {
 if ($e.EventID -notin '4625','4720' -or [long]$e.RecordId -le 0) {throw 'Unexpected event'}
 if ($e.Computer -notmatch '^[a-z0-9.-]{1,64}$' -or $e.SourceAddress -notmatch '^[a-f0-9:.-]{0,45}$' -or $e.TargetAccount.Length -gt 128) {throw 'Invalid event fields'}
 @{TimeGenerated=$now.ToString('o');EventTime=([datetimeoffset]::Parse($e.EventTime)).UtcDateTime.ToString('o');Computer=$e.Computer;EventID=[int]$e.EventID;RecordId=[long]$e.RecordId;SourceAddress=$e.SourceAddress;TargetAccount=$e.TargetAccount;Origin=if($Sample){'Sample'}elseif($Manual){'Manual'}else{'GuestExport'}}
})
if($ValidateOnly){return $rows}
. "$PSScriptRoot/Lab.ps1"
$rule=& $az rest -u "${dcr}?api-version=2023-03-11" | ConvertFrom-Json
if (!$rule.properties.endpoints.logsIngestion) {throw 'Ingestion endpoint unavailable'}
$url=$rule.properties.endpoints.logsIngestion+'/dataCollectionRules/'+$rule.properties.immutableId+'/streams/Custom-LabWindows?api-version=2023-01-01'
$file=New-TemporaryFile
try {
 [IO.File]::WriteAllText($file.FullName,(ConvertTo-Json -InputObject $rows -Compress))
 & $az rest --resource https://monitor.azure.com/ -m post -u $url --headers 'Content-Type=application/json' --body "@$($file.FullName)" -o none
 if ($LASTEXITCODE) {throw 'Upload failed'}
 "Accepted $($rows.Count) records. Verify ingestion in Logs."
} finally {Remove-Item -LiteralPath $file.FullName}
