# Runs no MSI installation: only an intentionally absent package is passed.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Provision.ps1') -Config unused -LibraryOnly
$root=Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$fixture=Join-Path $root ('dist/native-arguments-'+[Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($fixture)|Out-Null
$probe=Join-Path $fixture 'arguments.py'
Write-Utf8 $probe 'import json,sys; print(json.dumps({"args":sys.argv[1:]}))'
$cases=@('','/i','/qn','plain','with spaces','quoted"value','C:\trailing space\','dollar$()&;literal',('unicode-'+[char]0xe1))
$python=(Get-Command python.exe).Source
$r=Invoke-Native $python (@($probe)+$cases)
$actual=($r.Output | ConvertFrom-Json).args
if($actual.Count -ne $cases.Count){throw ('Argument count differs: '+$r.Output+' expected '+$cases.Count)}
for($i=0;$i -lt $cases.Count;$i++){if($actual[$i] -cne $cases[$i]){throw ('Argument differs at index '+$i)}}
foreach($name in 'missing.msi','missing package.msi'){
 $absent=Join-Path $fixture $name
 if(Test-Path -LiteralPath $absent){throw 'Expected absent MSI'}
 $r=Invoke-Native "$env:WINDIR\System32\msiexec.exe" @('/i',$absent,'/qn','/norestart') @(1619)
 if($r.Code -ne 1619){throw 'Expected valid MSI command with missing package (1619)'}
}
Write-Output 'Passed: literal argument round-trip and MSI parsing, with and without spaces. No software installed.'
