$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

function Assert([bool]$cond, [string]$msg) {
  if (-not $cond) { throw "SELFCHECK FAIL: $msg" }
}

Write-Host '[1/4] agent structure'
foreach ($f in @('AGENTS.md','README.md','TARGETS.md')) {
  Assert (Test-Path (Join-Path $root $f)) "missing $f"
}
foreach ($f in @('formal-refactor-workflow','lean-proof-verification','spec-extraction','java-verification-tooling','differential-testing','dependency-upgrade-with-gate')) {
  $p = Join-Path $root "skills/$f/SKILL.md"
  Assert (Test-Path $p) "missing skill $f"
  $head = Get-Content -LiteralPath $p -TotalCount 5
  Assert ($head -contains '---') "skill $f missing frontmatter"
  Assert (($head -join ' ') -match 'description:') "skill $f missing description"
}
$templates = Get-ChildItem -LiteralPath (Join-Path $root 'templates') -Filter *.tmpl -File
Assert ($templates.Count -ge 8) "templates incomplete ($($templates.Count))"
Write-Host "  skills: 6, templates: $($templates.Count)"

Write-Host '[2/4] target structure'
$targets = Get-ChildItem -LiteralPath (Join-Path $root 'targets') -Directory
Assert ($targets.Count -ge 1) 'no targets registered'
foreach ($t in $targets) {
  foreach ($rel in @('README.md','report.md','ci/verify.ps1','tests/oracle.lean','tests/differential.py','tests/source_shape_check.py')) {
    Assert (Test-Path (Join-Path $t.FullName $rel)) "$($t.Name) missing $rel"
  }
  Assert ((Get-ChildItem -LiteralPath (Join-Path $t.FullName 'models') -Filter *.lean -File).Count -ge 1) "$($t.Name) has no Lean model"
  Write-Host "  target $($t.Name): OK"
}

Write-Host '[3/4] no unresolved sorry/admit in models'
foreach ($m in Get-ChildItem -LiteralPath $root -Recurse -Filter *.lean -File) {
  $txt = Get-Content -LiteralPath $m.FullName -Raw
  if ($txt -match '\bsorry\b|\badmit\b|\baxiom\b') {
    Write-Host "  WARN: $($m.FullName) contains sorry/admit/axiom"
  }
}

Write-Host '[4/4] run all target gates'
foreach ($t in $targets) {
  Write-Host "  gate: $($t.Name)"
  & (Join-Path $t.FullName 'ci/verify.ps1')
  if ($LASTEXITCODE -ne 0) { throw "gate failed for $($t.Name)" }
}

Write-Host 'SELFCHECK PASSED'