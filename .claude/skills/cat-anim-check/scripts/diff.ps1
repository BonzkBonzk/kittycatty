param(
  [string]$Dir,          # a render folder
  [int]$A, [int]$B,      # two frame numbers
  [string]$Out
)
# Frame A in normal colours, painted red wherever frame B differs.
# Shows what actually moves (breathing should move the body, not the floor; a still part must stay grey).
Add-Type -AssemblyName System.Drawing
$bmA = [System.Drawing.Bitmap]::FromFile(("$Dir\f{0:D8}.png" -f $A)); $bmB = [System.Drawing.Bitmap]::FromFile(("$Dir\f{0:D8}.png" -f $B))
$w = $bmA.Width; $h = $bmA.Height; $rect = New-Object System.Drawing.Rectangle 0, 0, $w, $h
$ra = $bmA.LockBits($rect, 'ReadOnly', 'Format32bppArgb'); $rb = $bmB.LockBits($rect, 'ReadOnly', 'Format32bppArgb')
$n = $ra.Stride * $h; $x = New-Object byte[] $n; $y = New-Object byte[] $n
[Runtime.InteropServices.Marshal]::Copy($ra.Scan0, $x, 0, $n); [Runtime.InteropServices.Marshal]::Copy($rb.Scan0, $y, 0, $n)
$bmA.UnlockBits($ra); $bmB.UnlockBits($rb)
$changed = 0
for ($i = 0; $i -lt $n; $i += 4) {
  if ([math]::Abs([int]$x[$i + 1] - [int]$y[$i + 1]) -gt 20) { $x[$i] = 0; $x[$i + 1] = 0; $x[$i + 2] = 255; $changed++ }
}
$bmD = New-Object System.Drawing.Bitmap $w, $h; $rd = $bmD.LockBits($rect, 'WriteOnly', 'Format32bppArgb')
[Runtime.InteropServices.Marshal]::Copy($x, 0, $rd.Scan0, $n); $bmD.UnlockBits($rd); $bmD.Save($Out)
$bmA.Dispose(); $bmB.Dispose(); $bmD.Dispose()
"diff -> $Out ($changed px changed)"
