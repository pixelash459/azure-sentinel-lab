$ErrorActionPreference='Stop'
$az=(Get-Command az.cmd -ErrorAction SilentlyContinue).Source
if (!$az) { $az='C:\Program Files\Microsoft SDKs\Azure\CLI2\wbin\az.cmd' }
$rg='rg-sentinel-lab'
$ws='law-sentinel-pixelash459'
$root=& $az monitor log-analytics workspace show -g $rg -n $ws --query id -o tsv
if (!$root) {throw 'Select the lab subscription first'}
$dcr=$root.Split('/')[0..4] -join '/'
$dcr+='/providers/Microsoft.Insights/dataCollectionRules/dcr-lab-windows'
function Set-LabResource($url,$data){
 $file=New-TemporaryFile
 try {
  [IO.File]::WriteAllText($file.FullName,($data | ConvertTo-Json -Depth 10 -Compress))
  & $az rest -m put -u $url --body "@$($file.FullName)" --headers 'Content-Type=application/json' --query '[name,properties.provisioningState,properties.enabled]' -o json
  if ($LASTEXITCODE) {throw "Azure deployment failed"}
 } finally {Remove-Item -LiteralPath $file.FullName}
}
