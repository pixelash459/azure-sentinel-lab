. "$PSScriptRoot/Lab.ps1"
$si="$root/providers/Microsoft.SecurityInsights"
$api='2025-09-01'
$me=& $az ad signed-in-user show --query id -o tsv
$cases=& $az rest -u "$si/incidents?api-version=$api" | ConvertFrom-Json
if(!$me -or !$cases.value){throw 'Cannot verify lab incidents'}
$dup=($cases.value | Where-Object name -eq 'b821a582-ce3f-4cdf-bb1f-a347078196e2').properties
$test=($cases.value | Where-Object name -eq 'c9eb4052-07b7-4b3a-9d26-a64b1c3ca39d').properties
if(!$dup -or !$test){throw 'Expected lab cases missing'}
"MICROSOFT SENTINEL   /   Incident verification   /   $([datetime]::UtcNow.ToString('yyyy-MM-dd HH:mm')) UTC"
""
"CASE $($dup.incidentNumber)   $($dup.title)"
"Status          $($dup.status)   /   $($dup.classification)"
"Tag             $($dup.labels.labelName)"
"Comments        $($dup.additionalData.commentsCount)"
""
$dup.classificationComment -split '(?<=\.) '
""
"CASE $($test.incidentNumber)   $($test.title)"
"Created         $($test.createdTimeUtc)"
"Tag             $($test.labels.labelName)"
"Owner matches   $($test.owner.objectId -eq $me)"
"Alerts          $($test.additionalData.alertsCount)"
"Status          $($test.status)"
