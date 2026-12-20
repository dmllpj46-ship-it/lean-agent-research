param(
  [Parameter(Mandatory=$true)][string]$TargetId,
  [string]$Module = '',
  [string]$SourcePath = '',
  [string]$Method = '',
  [string]$JavaMainClass = 'com.example.Check',
  [string]$Prefix = '',
  [string]$ModelModule = '',
  [string]$RelativeFile = '',
  [string]$ExpectedSnippet = 'TODO: expected snippet',
  [string]$ForbiddenSnippet = 'TODO: forbidden snippet',
  [string]$Source = 'TBD',
  [string]$Status = '骨架已生成，待填写',
  [string]$LibsFrom = 'shopping-cart'
)
$ErrorActionPreference = 'Stop'
$agent = Split-Path -Parent $PSScriptRoot
if (-not $Module) { $Module = $TargetId }
if (-not $Prefix) {
  $Prefix = ($TargetId -split '[-_]' | ForEach-Object { $_.Substring(0,1).ToUpper() + $_.Substring(1) }) -join ''
}
if (-not $ModelModule) { $ModelModule = $Module }
if (-not $SourcePath) { $SourcePath = "projects/$TargetId/src" }
if (-not $RelativeFile) { $RelativeFile = 'src/Main.java' }

$t = Join-Path $agent "targets/$TargetId"
foreach ($d in @('specs','models','tests','ci','libs')) {
  New-Item -ItemType Directory -Force -Path (Join-Path $t $d) | Out-Null
}

$mapping = [ordered]@{
  'spec.md.tmpl'              = "specs/$Module.md"
  'model.lean.tmpl'           = "models/$ModelModule.lean"
  'oracle.lean.tmpl'          = 'tests/oracle.lean'
  'differential.py.tmpl'      = 'tests/differential.py'
  'source_shape_check.py.tmpl'= 'tests/source_shape_check.py'
  'verify.ps1.tmpl'           = 'ci/verify.ps1'
  'report.md.tmpl'            = 'report.md'
  'target-README.md.tmpl'     = 'README.md'
}
$repl = [ordered]@{
  '{{TARGET_ID}}'        = $TargetId
  '{{MODULE}}'           = $Module
  '{{SOURCE_PATH}}'      = $SourcePath
  '{{METHOD}}'           = $Method
  '{{JAVA_MAIN_CLASS}}'  = $JavaMainClass
  '{{PREFIX}}'           = $Prefix
  '{{MODEL_MODULE}}'     = $ModelModule
  '{{RELATIVE_FILE}}'    = $RelativeFile
  '{{EXPECTED_SNIPPET}}' = $ExpectedSnippet
  '{{FORBIDDEN_SNIPPET}}'= $ForbiddenSnippet
  '{{SOURCE}}'           = $Source
  '{{STATUS}}'           = $Status
  '{{DATE}}'             = (Get-Date -Format 'yyyy-MM-dd')
}
foreach ($kv in $mapping.GetEnumerator()) {
  $src = Join-Path (Join-Path $agent 'templates') $kv.Key
  if (-not (Test-Path $src)) { throw "missing template: $($kv.Key)" }
  $content = Get-Content -LiteralPath $src -Raw
  foreach ($r in $repl.GetEnumerator()) { $content = $content.Replace($r.Key, $r.Value) }
  $dst = Join-Path $t $kv.Value
  [IO.File]::WriteAllText($dst, $content, [Text.UTF8Encoding]::new($false))
}
$libsSrc = Join-Path $agent "targets/$LibsFrom/libs"
if (Test-Path $libsSrc) {
  Copy-Item -Path (Join-Path $libsSrc '*.jar') -Destination (Join-Path $t 'libs') -Force
}
Write-Host "TARGET CREATED: $t"
Write-Host 'Next: fill spec, model theorems, oracle cases, Java check, source-shape assertions; then run ci/verify.ps1 and register in TARGETS.md.'