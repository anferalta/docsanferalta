param([Parameter(Mandatory=$true)][string]$LegacyDirectory)
$ErrorActionPreference='Stop'
$root=Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$fixture=Join-Path $root ('dist/resume-resource-test-'+[Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($fixture)|Out-Null
$assembly=[Reflection.Assembly]::LoadFrom((Join-Path $root 'dist/AnferaltaDocs-Setup.exe'))
$method=$assembly.GetType('AnferaltaDocsSetup.CleanMachineWizard').GetMethod('ExtractResources',[Reflection.BindingFlags]'Static,NonPublic')
$extract=[Delegate]::CreateDelegate([Action[string,bool]],$method)
foreach($name in 'Provision.ps1','runtimes.json'){Copy-Item -LiteralPath (Join-Path $LegacyDirectory $name) -Destination (Join-Path $fixture $name)}
$blocked=$false
try{$extract.Invoke($fixture,$false)}catch{$blocked=$_.Exception.ToString() -like '*componente*alterado*';if(!$blocked){Write-Output $_.Exception.ToString()}}
if(!$blocked){throw 'Legacy changes must be rejected outside verified resume'}
$extract.Invoke($fixture,$true)
foreach($name in 'Provision.ps1','runtimes.json'){
 $old=(Get-FileHash -LiteralPath (Join-Path $LegacyDirectory $name) -Algorithm SHA256).Hash.ToLowerInvariant()
 $current=Join-Path $root ('dist/bootstrap-resources/'+$name)
 $currentHash=(Get-FileHash -LiteralPath $current -Algorithm SHA256).Hash.ToLowerInvariant()
 $backup=Join-Path $fixture ($name+'.before-'+$old.Substring(0,12))
 if($old -ne $currentHash -and (Get-FileHash -LiteralPath $backup -Algorithm SHA256).Hash.ToLowerInvariant() -ne $old){throw 'Legacy backup mismatch'}
 if((Get-FileHash -LiteralPath (Join-Path $fixture $name)).Hash -ne (Get-FileHash -LiteralPath $current).Hash){throw 'Upgrade mismatch'}
}
$extract.Invoke($fixture,$true)
[IO.File]::AppendAllText((Join-Path $fixture 'Provision.ps1'),'# unexpected change')
$blocked=$false
try{$extract.Invoke($fixture,$true)}catch{$blocked=$_.Exception.ToString() -like '*componente*alterado*';if(!$blocked){Write-Output $_.Exception.ToString()}}
if(!$blocked){throw 'Unknown modification accepted'}
Write-Output 'Passed: exact legacy upgrade, backups, repeat and unknown-file refusal. No installation state or services changed.'
