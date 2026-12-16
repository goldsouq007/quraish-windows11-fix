<#
  Quraish (Afkar Media, 2005) - Windows 10/11 fix kit
  Installs the game from YOUR OWN disc files and applies the modern-Windows fixes.
  No game files are included in this repository.
#>
param(
  [string]$DiscFolder = "",   # disc folder, .iso, .zip, or installed game folder
  [string]$GameDir    = "C:\Games\Quraish"
)
$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path

function Step($t) { Write-Host "`n== $t" -ForegroundColor Cyan }

# ---------- 0. Find the game: disc folder, .iso, .zip, or an installed copy ----------
# Real Downloads/Desktop/Documents locations (they may be moved, e.g. to OneDrive)
$downloads = try { (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path } catch { "$env:USERPROFILE\Downloads" }
$searchRoots = @((Resolve-Path (Join-Path $Here '..')).Path, $downloads, "$env:USERPROFILE\Downloads",
                 [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('MyDocuments')) |
  Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique

function Find-File($roots, $filter, $depth = 4) {
  foreach ($r in $roots) {
    $f = Get-ChildItem $r -Filter $filter -Recurse -Depth $depth -ErrorAction SilentlyContinue |
         Where-Object { $_.FullName -notlike "$GameDir*" -and $_.FullName -notlike "$Here*" -and $_.Name -notlike '*fix*' } |
         Select-Object -First 1
    if ($f) { return $f }
  }
}

$Source = $DiscFolder
if (-not $Source) {
  $msi = Find-File $searchRoots 'Quraish.msi' 6
  if ($msi) { $Source = $msi.DirectoryName }
}
if (-not $Source) {
  $iso = Find-File $searchRoots '*uraish*.iso'
  if ($iso) { $Source = $iso.FullName }
}
if (-not $Source) {
  $zip = Find-File $searchRoots '*uraish*.zip' 2
  if ($zip) { $Source = $zip.FullName }
}
if (-not $Source) {
  $exe = Find-File (@($searchRoots) + @("${env:ProgramFiles(x86)}\AfkarMedia", "$env:ProgramFiles\AfkarMedia", 'C:\Games')) 'Quraish.exe'
  if ($exe) { $Source = $exe.DirectoryName }
}
if (-not $Source -and (Test-Path (Join-Path $GameDir 'Quraish.exe')) -and (Test-Path (Join-Path $GameDir 'Database'))) {
  $Source = $GameDir   # already installed here: just (re)apply the fixes
}
if (-not $Source) {
  throw @"
Could not find Quraish. This kit needs ONE of these:
  - the disc files (a folder containing Quraish.msi, Quraish.cab, Quraish1.cab)
  - the disc as an .iso file, or a .zip of the disc
  - an already-installed Quraish folder (containing Quraish.exe and a Database folder)
Searched: $($searchRoots -join ', ')
Put it in Downloads, or run:  .\Install-QuraishFix.ps1 -DiscFolder "C:\path\to\it"
"@
}

# Unwrap .zip / .iso into a folder
if ($Source -like '*.zip') {
  Step "Unzipping $Source"
  $ex = Join-Path $env:TEMP 'Quraish_disc'
  if (Test-Path $ex) { Remove-Item $ex -Recurse -Force }
  Expand-Archive $Source $ex
  $inner = Get-ChildItem $ex -Recurse -Include 'Quraish.msi','*.iso','Quraish.exe' | Select-Object -First 1
  if (-not $inner) { throw "The zip $Source does not contain Quraish.msi, an .iso or Quraish.exe." }
  $Source = if ($inner.Extension -eq '.iso') { $inner.FullName } else { $inner.DirectoryName }
}
if ($Source -like '*.iso') {
  Step "Mounting $Source"
  $img = Mount-DiskImage -ImagePath $Source -PassThru
  $drive = ($img | Get-Volume).DriveLetter + ':\'
  $msi = Get-ChildItem $drive -Filter 'Quraish.msi' -Recurse -Depth 2 | Select-Object -First 1
  if (-not $msi) { throw "The image $Source does not contain Quraish.msi." }
  $Source = $msi.DirectoryName
}
Write-Host "Using: $Source"

# ---------- 1. Install the game files ----------
New-Item -ItemType Directory -Force $GameDir | Out-Null
if (Test-Path (Join-Path $Source 'Quraish.msi')) {
  $Unpacked = "$GameDir`_unpacked"
  Step "1/6 Installing the old InstallShield engine"
  if (Test-Path "$Source\ISScript10.Msi") { Start-Process msiexec -ArgumentList "/i `"$Source\ISScript10.Msi`" /qb /norestart" -Wait }

  Step "2/6 Unpacking the game (skips the 2005 DirectX installer)"
  if (Test-Path $Unpacked) { Remove-Item $Unpacked -Recurse -Force }
  Start-Process msiexec -ArgumentList "/a `"$Source\Quraish.msi`" /qb TARGETDIR=`"$Unpacked`"" -Wait
  $src = Join-Path $Unpacked 'program files\AfkarMedia\Quraish'
  if (-not (Test-Path "$src\Quraish.exe")) { throw "Unpacking failed: $src\Quraish.exe not found." }
  robocopy $src $GameDir /E /NFL /NDL /NJH /NJS | Out-Null
  $dllRoot = $Unpacked
} else {
  Step "1-2/6 Copying the installed game from $Source"
  if (-not (Test-Path (Join-Path $Source 'Database'))) { throw "$Source has Quraish.exe but no Database folder - copy the whole game folder." }
  if ((Resolve-Path $Source).Path -ne (Resolve-Path $GameDir).Path) { robocopy $Source $GameDir /E /NFL /NDL /NJH /NJS | Out-Null }
  $dllRoot = $Source
}
foreach ($dll in 'msvcr71.dll','msvcp71.dll','mfc71.dll','mfc71u.dll','msvcp60.dll','msvcirt.dll') {
  if (-not (Test-Path (Join-Path $GameDir $dll))) {
    $f = Get-ChildItem $dllRoot -Recurse -Filter $dll -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($f) { Copy-Item $f.FullName $GameDir -Force } else { Write-Warning "$dll not found - if the game won't start, install the 'Visual C++ 2003 runtime'." }
  }
}

# ---------- 2. Patch Quraish.exe ----------
Step "3/6 Patching Quraish.exe (3 crash fixes)"
try { & (Join-Path $Here 'tools\Patch-QuraishExe.ps1') -Exe (Join-Path $GameDir 'Quraish.exe') }
catch { Write-Warning "$($_.Exception.Message) The other fixes will still be applied." }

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
if ($Unpacked) { Write-Host "You can delete $Unpacked once the game works." }
