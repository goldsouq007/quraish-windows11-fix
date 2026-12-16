param([Parameter(Mandatory)][string]$Exe)
# SHA-256 of the original Quraish.exe v1.0 (2005) and of the patched result
$Original = '37A6A34F91D7E209A7B2F6D16BBAE02B7F2334B1D819B255EC733ADD24D897DA'
$Patched  = '373A052E1E5F4C910BE587162FEC2738474038741AE7F420D6C40D2611018F04'
$h = (Get-FileHash $Exe -Algorithm SHA256).Hash
if ($h -eq $Patched) { Write-Host 'Quraish.exe is already patched.'; return }
if ($h -ne $Original) { throw "Quraish.exe is not the expected 2005 v1.0 file (SHA-256 $h). Not patching." }
Copy-Item $Exe "$Exe.original" -Force
$b = [IO.File]::ReadAllBytes($Exe)
# file offset -> new bytes (see PATCHES.md)
$patches = [ordered]@{
  0x000230 = '000d'                         # .text VirtualSize -> covers code cave
  0x07F0A0 = 'b8903165009090'               # blank map name: use "" instead of NULL
  0x0AD418 = 'e976010000'                   # script scan: trampoline to "not found" path
  0x0AD496 = 'eb8090'                       # script scan: don't read list[-1]
  0x0AD52C = 'e94f47120090'                 # script call: jump to null-value guard
  0x1D1C80 = '8b4e048b437c85c97505b9f81c5d' # null-value guard (code cave)
  0x1D1C8F = 'e99eb8edff'                   # back to original code
}
foreach ($off in $patches.Keys) {
  $hex = $patches[$off]
  for ($i = 0; $i -lt $hex.Length; $i += 2) { $b[$off + $i/2] = [Convert]::ToByte($hex.Substring($i,2),16) }
}
[IO.File]::WriteAllBytes($Exe, $b)
$h2 = (Get-FileHash $Exe -Algorithm SHA256).Hash
if ($h2 -ne $Patched) { Copy-Item "$Exe.original" $Exe -Force; throw 'Patch result did not verify; original restored.' }
Write-Host 'Quraish.exe patched and verified. Original kept as Quraish.exe.original'
