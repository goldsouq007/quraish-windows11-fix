param([Parameter(Mandatory)][string]$Source, [Parameter(Mandatory)][string]$Target)
# Applies the Quraish settings to dgVoodoo's own default dgVoodoo.conf
$changes = @{
  'General'     = @{ ScalingMode = 'stretched_ar' }
  'GeneralExt'  = @{ DesktopBitDepth = '32'; ColorSpace = 'argb8888_srgb'; SystemHookFlags = 'cursor' }
  'DirectX'     = @{ VideoCard = 'geforce_fx_5700_ultra'; Filtering = '16'; Antialiasing = '4x'; dgVoodooWatermark = 'false' }
  'DirectXExt'  = @{ Dithering = 'disabled'; Default3DRenderFormat = 'argb8888' }
}
$section = ''; $out = foreach ($line in Get-Content $Source) {
  if ($line -match '^\[(.+)\]') { $section = $Matches[1] }
  elseif ($line -match '^(\w+)(\s*=)' -and $changes.ContainsKey($section) -and $changes[$section].ContainsKey($Matches[1])) {
    $line = $Matches[1] + $Matches[2] + ' ' + $changes[$section][$Matches[1]]
  }
  $line
}
# OutputAPI lives in [General]
$out = $out -replace '^(OutputAPI\s*=).*$', '$1 d3d11_fl11_0'
Set-Content $Target $out -Encoding ASCII
Write-Host "dgVoodoo.conf written to $Target"
