 . "$PSScriptRoot/Lab.ps1"
$columns=@('TimeGenerated:datetime','EventTime:datetime','Computer:string','EventID:int','RecordId:long','SourceAddress:string','TargetAccount:string','Origin:string') | ForEach-Object { $n,$t=$_.Split(':'); @{name=$n;type=$t} }
Set-LabResource "$root/tables/LabWindows_CL?api-version=2022-10-01" @{properties=@{schema=@{name='LabWindows_CL';columns=$columns}}}
Set-LabResource "${dcr}?api-version=2023-03-11" @{location='uaenorth';kind='Direct';properties=@{
 streamDeclarations=@{'Custom-LabWindows'=@{columns=$columns}}
 destinations=@{logAnalytics=@(@{name='lab';workspaceResourceId=$root})}
 dataFlows=@(@{streams=@('Custom-LabWindows');destinations=@('lab');transformKql='source';outputStream='Custom-LabWindows_CL'})
}}
