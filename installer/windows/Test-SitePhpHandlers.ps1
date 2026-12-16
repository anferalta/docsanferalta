# Contract test of the site-scoped MWA calls; never opens real IIS configuration.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Provision.ps1') -Config unused -LibraryOnly
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
public class LabHandlerCollection {
 public List<Dictionary<string,object>> Items = new List<Dictionary<string,object>>();
 public void Clear(){Items.Clear();}
 public Dictionary<string,object> CreateElement(string name){if(name!="add")throw new Exception("Unexpected element");return new Dictionary<string,object>();}
 public void Add(Dictionary<string,object> item){Items.Add(item);}
}
public class LabHandlerSection {
 public LabHandlerCollection Handlers = new LabHandlerCollection();
 public LabHandlerCollection GetCollection(){return Handlers;}
}
public class LabAppHostConfiguration {
 public LabHandlerSection Section = new LabHandlerSection();
 public string RequestedLocation;
 public LabHandlerSection GetSection(string path,string location){
  if(path!="system.webServer/handlers" || location!="AnferaltaDocs")throw new Exception("Wrong configuration scope");
  RequestedLocation=location;return Section;
 }
}
public class LabSiteManager {
 public LabAppHostConfiguration Config = new LabAppHostConfiguration();
 public int Commits;
 public LabAppHostConfiguration GetApplicationHostConfiguration(){return Config;}
 public void CommitChanges(){Commits++;}
}
'@
$manager=New-Object LabSiteManager
$cgi='C:\Lab with spaces\php\php-cgi.exe'
Set-SitePhpHandlers $manager 'AnferaltaDocs' $cgi
$items=$manager.Config.Section.Handlers.Items
if($items.Count -ne 2){throw 'Expected front controller and static file handler'}
if($items[0]['scriptProcessor'] -ne $cgi -or $items[0]['path'] -ne 'index.php' -or $items[0]['verb'] -ne 'GET,HEAD,POST' -or $items[0]['modules'] -ne 'FastCgiModule'){throw 'Front controller contract mismatch'}
if($items[1]['path'] -ne '*' -or $items[1]['verb'] -ne 'GET,HEAD' -or $items[1]['requireAccess'] -ne 'Read'){throw 'Static file contract mismatch'}
Set-SitePhpHandlers $manager 'AnferaltaDocs' $cgi
if($items.Count -ne 2 -or $manager.Commits -ne 2){throw 'Repeat creates duplicates'}
$source=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Provision.ps1'))
if($source.Contains('<handlers>') -or $source.Contains("@('unlock','config'")){throw 'Lower-level handler override or appcmd unlock remains'}
Write-Output 'Passed: site-only handler contract, paths with spaces, repeat without duplicates, no web.config handlers or global unlock. Real IIS validation remains pending in VM.'
