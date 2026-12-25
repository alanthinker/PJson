# PJson Zed 扩展一键安装 (Windows)
# 用法: pwsh -File install.ps1   (幂等, 可重复运行)
$ErrorActionPreference = 'Stop'
$extDir = $PSScriptRoot
$zedLocal = Join-Path $env:LOCALAPPDATA 'Zed'
$zedRoaming = Join-Path $env:APPDATA 'Zed'

# 1) junction: installed\pjson -> 本目录 (mklink /J 的 PowerShell 等价物, 无需管理员)
$installed = Join-Path $zedLocal 'extensions\installed'
$link = Join-Path $installed 'pjson'
if (-not (Test-Path $link)) {
    New-Item -ItemType Directory -Force -Path $installed | Out-Null
    New-Item -ItemType Junction -Path $link -Target $extDir | Out-Null
    Write-Host "junction created: $link -> $extDir"
} else {
    Write-Host "junction exists: $link"
}

# 2) index.json 登记扩展与语言
$idxPath = Join-Path $zedLocal 'extensions\index.json'
$idx = $null
if (Test-Path $idxPath) { $idx = Get-Content $idxPath -Raw | ConvertFrom-Json }
if (-not $idx) { $idx = [pscustomobject]@{ extensions = [pscustomobject]@{}; themes = [pscustomobject]@{}; icon_themes = [pscustomobject]@{}; languages = [pscustomobject]@{} } }
if (-not $idx.extensions.PSObject.Properties['pjson']) {
    $manifestJson = @'
{
  "manifest": {
    "id": "pjson", "name": "PJSON", "version": "0.2.0", "schema_version": 1,
    "description": "pjson language support with a custom tree-sitter grammar (unquoted keys, GA strings, comments).",
    "repository": "local", "authors": ["Alan"],
    "lib": { "kind": null, "version": null },
    "themes": [],
    "languages": ["languages/pjson"],
    "grammars": { "pjson": { "repository": "grammar", "rev": "HEAD", "path": null } },
    "language_servers": {}, "context_servers": {}, "slash_commands": {},
    "snippets": null, "capabilities": []
  },
  "dev": true
}
'@
    $idx.extensions | Add-Member -NotePropertyName 'pjson' -NotePropertyValue ($manifestJson | ConvertFrom-Json) -Force
    Write-Host 'index.json: extensions.pjson added'
}
if (-not $idx.languages.PSObject.Properties['pjson']) {
    $langJson = @'
{
  "extension": "pjson", "path": "languages/pjson",
  "matcher": { "path_suffixes": ["pjson", "psjson"], "first_line_pattern": null, "modeline_aliases": [] },
  "hidden": false, "grammar": "pjson", "query_files": 15
}
'@
    $idx.languages | Add-Member -NotePropertyName 'pjson' -NotePropertyValue ($langJson | ConvertFrom-Json) -Force
    Write-Host 'index.json: languages.pjson added'
}
$idx | ConvertTo-Json -Depth 30 | Set-Content $idxPath -Encoding utf8

# 3) 主题
$themeDst = Join-Path $zedRoaming 'themes\vscode-light-plus-clone.json'
if (-not (Test-Path $themeDst)) {
    New-Item -ItemType Directory -Force -Path (Split-Path $themeDst) | Out-Null
    Copy-Item (Join-Path $extDir 'theme\vscode-light-plus-clone.json') $themeDst -Force
    Write-Host "theme installed: $themeDst"
} else {
    Copy-Item (Join-Path $extDir 'theme\vscode-light-plus-clone.json') $themeDst -Force
    Write-Host "theme updated: $themeDst"
}

# 4) settings.json: theme.light 指向克隆主题
$settingsPath = Join-Path $zedRoaming 'settings.json'
$sc = Get-Content $settingsPath -Raw
if ($sc -notmatch '"VSCode Light\+ \(clone\)"') {
    $sc = $sc -replace '"light":\s*"[^"]*"', '"light": "VSCode Light+ (clone)"'
    [System.IO.File]::WriteAllText($settingsPath, $sc)
    Write-Host 'settings.json: theme.light set'
} else {
    Write-Host 'settings.json: theme.light already set'
}

Write-Host ''
Write-Host 'Done. Restart Zed to apply.'