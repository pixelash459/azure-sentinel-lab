param([string]$Path=(Join-Path ([Environment]::GetFolderPath("Desktop")) "selected-events.csv"))
$ErrorActionPreference='Stop'
$records=Get-WinEvent -FilterHashtable @{LogName='Security';Id=4625,4720} -MaxEvents 500
$records | ForEach-Object {
 $fields=@{}
 foreach ($item in ([xml]$_.ToXml()).Event.EventData.Data) {$fields[$item.Name]=$item.InnerText}
 [pscustomobject]@{Computer=$env:COMPUTERNAME;RecordId=$_.RecordId;EventID=$_.Id;EventTime=$_.TimeCreated.ToUniversalTime().ToString('o');SourceAddress=$fields['IpAddress'];TargetAccount=$fields['TargetUserName']}
} | Export-Csv -LiteralPath $Path -NoClobber -NoTypeInformation -Encoding UTF8
