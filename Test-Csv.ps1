$ErrorActionPreference='Stop'
function Get-WinEvent {
 param($FilterHashtable,$MaxEvents)
 if ($FilterHashtable.LogName -ne 'Security' -or $MaxEvents -ne 500) {throw 'Unexpected filter'}
 foreach($id in $FilterHashtable.Id){
  $event=[pscustomobject]@{Id=$id;RecordId=$id;TimeCreated=[datetime]::UtcNow}
  $event | Add-Member ScriptMethod ToXml {
   $ip=if($this.Id -eq 4625){'<Data Name="IpAddress">192.0.2.12</Data>'}
   '<Event><EventData><Data Name="TargetUserName">fixture</Data>'+ $ip +'</EventData></Event>'
  }
  $event
 }
}
$path=Join-Path ([IO.Path]::GetTempPath()) ("lab-"+[guid]::NewGuid()+".csv")
try {
 & "$PSScriptRoot/Export-Events.ps1" -Path $path
 $rows=@(& "$PSScriptRoot/Import-Events.ps1" -Path $path -ValidateOnly)
 if ($rows.Count -ne 2 -or $rows[0].SourceAddress -ne '192.0.2.12' -or $rows[1].SourceAddress -or $rows[1].TargetAccount -ne 'fixture') {throw 'CSV field mismatch'}
 if ($rows[0].EventID -ne 4625 -or $rows[1].EventID -ne 4720 -or $rows[0].Origin -ne 'GuestExport') {throw 'CSV metadata mismatch'}
 'Offline CSV fixture passed. No Azure upload.'
} finally {
 if(Test-Path -LiteralPath $path){Remove-Item -LiteralPath $path}
}
