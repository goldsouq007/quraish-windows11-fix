<#
  Quraish (Afkar Media, 2005) - Windows 10/11 fix kit
  Installs the game from YOUR OWN disc files and applies the modern-Windows fixes.
  No game files are included in this repository.
#>
param(
  [string]$DiscFolder = "",
  [string]$GameDir    = "C:\Games\Quraish"
)
$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path

function Step($t) { Write-Host "`n== $t" -ForegroundColor Cyan }

# ---------- 0. Find the disc files ----------
if (-not $DiscFolder) {
  $candidates = @(
    (Join-Path $Here '..'),
    "$env:USERPROFILE\Downloads\Quraish_Win_EN-AR_Disc-Image\Quraish",
    "$env:USERPROFILE\Downloads\Quraish"
  )
  foreach ($c in $candidates) { if (Test-Path (Join-Path $c 'Quraish.msi')) { $DiscFolder = (Resolve-Path $c).Path; break } }
  if (-not $DiscFolder) {
    # Also look in folders next to this kit (e.g. kit extracted beside the disc files)
    $found = Get-ChildItem (Join-Path $Here '..') -Filter 'Quraish.msi' -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { $DiscFolder = $found.DirectoryName }
  }
}
if (-not $DiscFolder -or -not (Test-Path (Join-Path $DiscFolder 'Quraish.msi'))) {
  throw "Could not find Quraish.msi. Run again with -DiscFolder 'path\to\the\disc\files'."
}
Write-Host "Disc files: $DiscFolder"
$Unpacked = "$GameDir`_unpacked"

# ---------- 1. Install the game files ----------
Step "1/6 Installing the old InstallShield engine"
Start-Process msiexec -ArgumentList "/i `"$DiscFolder\ISScript10.Msi`" /qb /norestart" -Wait

Step "2/6 Unpacking the game (skips the 2005 DirectX installer)"
if (Test-Path $Unpacked) { Remove-Item $Unpacked -Recurse -Force }
Start-Process msiexec -ArgumentList "/a `"$DiscFolder\Quraish.msi`" /qb TARGETDIR=`"$Unpacked`"" -Wait
$src = Join-Path $Unpacked 'program files\AfkarMedia\Quraish'
if (-not (Test-Path "$src\Quraish.exe")) { throw "Unpacking failed: $src\Quraish.exe not found." }
New-Item -ItemType Directory -Force $GameDir | Out-Null
robocopy $src $GameDir /E /NFL /NDL /NJH /NJS | Out-Null
foreach ($dll in 'msvcr71.dll','msvcp71.dll','mfc71.dll','mfc71u.dll','msvcp60.dll','msvcirt.dll') {
  $f = Get-ChildItem $Unpacked -Recurse -Filter $dll -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($f) { Copy-Item $f.FullName $GameDir -Force }
}

# ---------- 2. Patch Quraish.exe ----------
Step "3/6 Patching Quraish.exe (3 crash fixes)"
& (Join-Path $Here 'tools\Patch-QuraishExe.ps1') -Exe (Join-Path $GameDir 'Quraish.exe')

# ---------- 3. dgVoodoo2 graphics converter ----------
Step "4/6 Downloading dgVoodoo2 2.87.6 (graphics converter, from its official GitHub)"
$zipUrl = 'https://github.com/dege-diosg/dgVoodoo2/releases/download/2.87.6/dgVoodoo2_87_6.zip'
$zipSha = '9AFA493396FEEC7108F42A2D97661EEF96BBAAC5ADDF0DFB5CFBC3001CD76A0A'
$tmp = Join-Path $env:TEMP 'dgVoodoo2_87_6'
$zip = "$tmp.zip"
Invoke-WebRequest $zipUrl -OutFile $zip -UseBasicParsing
if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $zipSha) { throw "dgVoodoo2 download did not match the expected checksum." }
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
Expand-Archive $zip $tmp
Copy-Item "$tmp\MS\x86\D3D9.dll" $GameDir -Force
& (Join-Path $Here 'tools\Set-DgVoodooConf.ps1') -Source "$tmp\dgVoodoo.conf" -Target (Join-Path $GameDir 'dgVoodoo.conf')

# ---------- 4. Game settings + team colour fix ----------
Step "5/6 Game settings and team-colour fix"
Copy-Item (Join-Path $Here 'config\QurSettings.sct') $GameDir -Force
$fx = Join-Path $GameDir 'Database\QurGraphics_BasicStates.fx'
$fxText = [IO.File]::ReadAllText($fx)
if ($fxText -match 'BlendTextureAlphaPM;') {
  Copy-Item $fx "$fx.original" -Force
  $fxText = $fxText.Replace('ColorOp[0] = BlendTextureAlphaPM;', 'ColorOp[0] = BlendTextureAlpha; // was BlendTextureAlphaPM - patched for modern GPUs')
  [IO.File]::WriteAllText($fx, $fxText)
}

# ---------- 5. Launchers ----------
Step "6/6 Launchers"
foreach ($l in @(@{Name='English';Lang='eng'}, @{Name='Arabic';Lang='arb'})) {
  $bat = Join-Path $GameDir "Play Quraish ($($l.Name)).bat"
  (Get-Content (Join-Path $Here 'launchers\Play Quraish.bat.template') -Raw).Replace('{LANG}', $l.Lang).Replace('{GAMEDIR}', $GameDir) |
    Set-Content $bat -Encoding ASCII
  Copy-Item $bat ([Environment]::GetFolderPath('Desktop')) -Force
}
Copy-Item (Join-Path $Here 'tools\Crash report.bat') $GameDir -Force

Write-Host "`nDone. Start the game with 'Play Quraish (English)' on your desktop." -ForegroundColor Green
Write-Host "You can delete $Unpacked once the game works."
