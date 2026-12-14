$ErrorActionPreference = 'Stop'
$statusPath = Join-Path $PSScriptRoot '../../translation-status.txt'
$chartPath = Join-Path $PSScriptRoot '../translation-progress.svg'

$counts = @{ New = 0; Translated = 0; Reviewed = 0; Tested = 0 }
$total = 0
foreach ($line in [IO.File]::ReadLines($statusPath)) {
    $total++
    if ($line -cnotmatch '^".*" \| (New|Translated|Reviewed|Tested) \| \d{4}-\d{2}-\d{2}$') {
        throw "Invalid entry in translation-status.txt at line $total."
    }
    $counts[$Matches[1]]++
}
if (!$total) { throw 'translation-status.txt is empty.' }

$stages = @(
    @{ Label = 'Přeloženo'; Count = $total - $counts.New; Color = '#2563eb' }
    @{ Label = 'Po korektuře'; Count = $counts.Reviewed + $counts.Tested; Color = '#0d9488' }
    @{ Label = 'Ověřeno ve hře'; Count = $counts.Tested; Color = '#9333ea' }
)

$cs = [cultureinfo]::GetCultureInfo('cs-CZ')
$rows = for ($i = 0; $i -lt $stages.Length; $i++) {
    $stage = $stages[$i]
    $ratio = $stage.Count / $total
    $percent = ($ratio * 100).ToString('0.##', $cs)
    if ($percent -eq '100' -and $stage.Count -lt $total) { $percent = '&gt;99,99' }
    if ($percent -eq '0' -and $stage.Count -gt 0) { $percent = '&lt;0,01' }
    $width = ($ratio * 600).ToString('0.###', [cultureinfo]::InvariantCulture)
    $fraction = '{0} / {1}' -f $stage.Count.ToString('N0', $cs), $total.ToString('N0', $cs)
    @"
  <g transform="translate(20 $($i * 60 + 12))">
    <text y="20" font-weight="600">$($stage.Label)</text>
    <text x="478" y="20" text-anchor="end">$fraction</text>
    <text x="600" y="20" text-anchor="end" font-weight="600">$percent %</text>
    <rect class="track" y="31" width="600" height="12" rx="6"/>
    <rect y="31" width="$width" height="12" rx="6" fill="$($stage.Color)"/>
  </g>
"@
}

$svg = @"
<svg xmlns="http://www.w3.org/2000/svg" width="640" height="192" viewBox="0 0 640 192" role="img" aria-labelledby="title">
  <title id="title">Stav překladu</title>
  <style>
    .panel { fill: #f6f8fa }
    .track { fill: #dce3eb }
    text { fill: #1f2937; font-family: Arial, sans-serif; font-size: 18px }
    @media (prefers-color-scheme: dark) {
      .panel { fill: #161b22 }
      .track { fill: #343e4c }
      text { fill: #f0f6fc }
    }
  </style>
  <rect class="panel" width="640" height="192" rx="12"/>
$($rows -join "`n")
</svg>
"@
[IO.File]::WriteAllText($chartPath, $svg.Replace("`r`n", "`n") + "`n")
