$ErrorActionPreference = 'Stop'
# 安装 Temurin JDK 17 到 ~/.local（无需管理员权限），带 SHA-256 校验。
# 版本/哈希来自 Adoptium API；升级时重新查询并替换下面的 URL 与 HASH。
$url  = 'https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_windows_hotspot_17.0.21.1_2.zip'
$hash = 'eafba0944f777abdc74d5aad16049c9b5a1275b6ce99e2939ba9f7f3e6f08c87'
$py   = 'C:\Users\WaterZhong\.workbuddy-ai\binaries\python\versions\3.13.12\python.exe'
if (-not (Test-Path $py)) { $py = 'python' }
$dl = 'C:\Users\WaterZhong\.agents\skills\py-download\scripts\download.py'
$zip = Join-Path $env:TEMP 'opencode\jdk17.zip'
& $py $dl $url -o $zip --sha256 $hash --jobs 8
if ($LASTEXITCODE -ne 0) { throw 'JDK download failed' }
& $py -c "import zipfile,sys; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" $zip (Join-Path $env:USERPROFILE '.local')
$jdk = Get-ChildItem -LiteralPath (Join-Path $env:USERPROFILE '.local') -Directory -Filter 'jdk-17*' | Select-Object -First 1
& "$($jdk.FullName)\bin\java.exe" -version

[Environment]::SetEnvironmentVariable('JAVA_HOME', $jdk.FullName, 'User')
$bin = Join-Path $jdk.FullName 'bin'
$up = [Environment]::GetEnvironmentVariable('Path','User')
$parts = @()
if ($up) { $parts = $up -split ';' | Where-Object { $_ -ne '' -and $_ -ne $bin } }
$parts += $bin
[Environment]::SetEnvironmentVariable('Path', ($parts -join ';'), 'User')
Write-Output "JDK installed: $($jdk.FullName)"
Write-Output 'JAVA_HOME/Path set at User scope (new shells pick it up).'
