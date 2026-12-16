param([string] $Destination = 'C:\AnferaltaDocs')
$ErrorActionPreference = 'Stop'
$app = Join-Path $Destination 'app'
$configPath = Join-Path $app 'public\web.config'
if (!(Test-Path -LiteralPath $configPath -PathType Leaf)) { throw 'web.config da instalacao nao encontrado.' }
[xml] $config = Get-Content -LiteralPath $configPath -Raw
$rule = $config.SelectSingleNode('/configuration/system.webServer/rewrite/rules/rule[@name="Block private paths"]/match')
$old = '(^|/)(\.|vendor(/|$)|App(/|$)|secrets(/|$)|storage(/|$)|backups(/|$)|uploads(/|$))|\.php(/|$)'
$new = '(^|/)\.|^(vendor|App|secrets|storage|backups|uploads)(/|$)|\.php(/|$)'
if (!$rule -or $rule.url -notin @($old, $new)) { throw 'Regra IIS diferente da esperada. Nenhum ficheiro alterado.' }
$files = Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'templates') -Recurse -File
if ($files.Count -ne 12) { throw 'Pacote de templates incompleto. Nenhum ficheiro alterado.' }
$backup = Join-Path $Destination ('bootstrap\admin-pages-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path $backup | Out-Null
Copy-Item -LiteralPath $configPath -Destination (Join-Path $backup 'web.config')
foreach ($file in $files) {
    $relative = $file.FullName.Substring((Join-Path $PSScriptRoot 'templates').Length).TrimStart('\')
    $target = Join-Path (Join-Path $app 'App\Views\admin') $relative
    if (Test-Path -LiteralPath $target) {
        $saved = Join-Path $backup $relative
        New-Item -ItemType Directory -Force -Path (Split-Path $saved) | Out-Null
        Copy-Item -LiteralPath $target -Destination $saved
    }
}
foreach ($file in $files) {
    $relative = $file.FullName.Substring((Join-Path $PSScriptRoot 'templates').Length).TrimStart('\')
    $target = Join-Path (Join-Path $app 'App\Views\admin') $relative
    New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
    Copy-Item -LiteralPath $file.FullName -Destination $target -Force
}
$rule.SetAttribute('url', $new)
$config.Save($configPath)
Write-Host "Correcao aplicada. Copia dos originais: $backup"
Write-Host 'Atualize /admin/logs e /admin/backups no navegador. Nao foi alterada a base de dados.'
