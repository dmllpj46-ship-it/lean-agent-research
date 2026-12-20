$ErrorActionPreference = 'Stop'
$root  = Split-Path -Parent $PSScriptRoot
$model = Join-Path $root 'models'
$tmp   = Join-Path $env:TEMP 'lean-agent-onlinebookstore'
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

function Find-Javac {
  $cands = @()
  if ($env:JAVA_HOME) { $cands += (Join-Path $env:JAVA_HOME 'bin\javac.exe') }
  # 扫描真实 JDK 目录，优先于 PATH 上的 shim（shim 的父目录没有 java.exe）
  $cands += (Get-ChildItem -LiteralPath (Join-Path $env:USERPROFILE '.local') -Directory -Filter 'jdk-*' -ErrorAction SilentlyContinue |
             ForEach-Object { Join-Path $_.FullName 'bin\javac.exe' })
  $c = Get-Command javac -ErrorAction SilentlyContinue
  if ($c) { $cands += $c.Source }
  foreach ($x in $cands) { if ($x -and (Test-Path $x)) { return $x } }
  return $null
}

Write-Host '[1/5] kernel-check all Lean models'
$leanFiles = Get-ChildItem -LiteralPath $model -Filter *.lean -File
foreach ($f in $leanFiles) {
  & lean $f.FullName
  if ($LASTEXITCODE -ne 0) { throw "lean failed: $($f.Name)" }
}
Write-Host "  $($leanFiles.Count) model file(s) checked"

Write-Host '[2/5] compile oleans for import'
foreach ($f in $leanFiles) {
  & lean -R $model -o (Join-Path $model "$($f.BaseName).olean") $f.FullName
  if ($LASTEXITCODE -ne 0) { throw "olean compile failed: $($f.BaseName)" }
}

Write-Host '[3/5] differential test (Lean oracle vs real Java when JDK available)'
$env:LEAN_PATH = $model
& lean --run (Join-Path $root 'tests/oracle.lean') | Set-Content -Path (Join-Path $tmp 'lean.out') -Encoding ascii
if ($LASTEXITCODE -ne 0) { throw 'Lean oracle failed' }
$javac = Find-Javac
if ($javac) {
  $javaBin = Split-Path -Parent $javac
  $classes = Join-Path $tmp 'classes'
  New-Item -ItemType Directory -Force -Path $classes | Out-Null
  $src = Join-Path $root '../../../projects/onlinebookstore/src/main/java'
  $prod = Join-Path $tmp 'project-classes'
  New-Item -ItemType Directory -Force -Path $prod | Out-Null
  $jars = (Get-ChildItem -LiteralPath (Join-Path $root 'libs') -Filter *.jar | ForEach-Object { $_.FullName }) -join ';'
  $srcFiles = Get-ChildItem -LiteralPath $src -Recurse -File -Filter *.java | ForEach-Object { $_.FullName }
  & "$javac" -encoding UTF-8 -cp $jars -d $prod @srcFiles 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'production compile failed' }
  & "$javac" -encoding UTF-8 -cp "$prod;$jars" -d $classes (Join-Path $root 'tests/StoreUtilDifferentialCheck.java')
  if ($LASTEXITCODE -ne 0) { throw 'javac DifferentialCheck failed' }
  & "$javaBin\java.exe" -cp "$classes;$prod;$jars" com.bittercode.check.StoreUtilDifferentialCheck | Set-Content -Path (Join-Path $tmp 'java.out') -Encoding ascii
  if ($LASTEXITCODE -ne 0) { throw 'java DifferentialCheck failed' }
  $a = (Get-Content (Join-Path $tmp 'java.out') -Raw).Trim() -replace "`r", ''
  $b = (Get-Content (Join-Path $tmp 'lean.out') -Raw).Trim() -replace "`r", ''
  if ($a -ne $b) { throw "REAL JAVA DIFFERENTIAL MISMATCH`nJAVA:`n$a`nLEAN:`n$b" }
  Write-Host "  REAL JAVA DIFFERENTIAL PASS (JDK: $(Split-Path -Parent $javaBin))"
} else {
  Write-Host '  JDK not found - falling back to Python port (NOT real Java execution)'
  python (Join-Path $root 'tests/differential.py')
  if ($LASTEXITCODE -ne 0) { throw 'differential test failed' }
}

Write-Host '[4/5] source shape check'
python (Join-Path $root 'tests/source_shape_check.py')
if ($LASTEXITCODE -ne 0) { throw 'source shape check failed' }

Write-Host '[5/5] full project compile + report'
if ($javac) {
  Write-Host "  FULL PROJECT COMPILE PASS ($($srcFiles.Count) files, compiled in step 3)"
} else {
  Write-Host '  WARN: JDK not found, full project compile skipped'
}
if (-not (Test-Path (Join-Path $root 'report.md'))) { throw 'report.md missing' }

Write-Host 'ALL CHECKS PASSED'