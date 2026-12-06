param(
  [string]$Dir,          # a render folder that contains a picture swap
  [int]$Cut,             # first frame of the new picture
  [string]$Out,
  [double]$Scale = 1.0
)
# Last frame before a swap and first frame after it, side by side and overlaid (50/50) at full size.
# In the overlay the two heads should nearly sit on top of each other; a big double head = the swap pops.
Add-Type -AssemblyName System.Drawing
$a = [System.Drawing.Image]::FromFile(("$Dir\f{0:D8}.png" -f ($Cut - 1)))
$b = [System.Drawing.Image]::FromFile(("$Dir\f{0:D8}.png" -f $Cut))
$w = [int]($a.Width * $Scale); $h = [int]($a.Height * $Scale)
$bm = New-Object System.Drawing.Bitmap ($w * 3), $h
$g = [System.Drawing.Graphics]::FromImage($bm); $g.InterpolationMode = 'HighQualityBicubic'
$g.DrawImage($a, 0, 0, $w, $h); $g.DrawImage($b, $w, 0, $w, $h)
$g.DrawImage($a, 2 * $w, 0, $w, $h)
$cm = New-Object System.Drawing.Imaging.ColorMatrix; $cm.Matrix33 = 0.5
$ia = New-Object System.Drawing.Imaging.ImageAttributes; $ia.SetColorMatrix($cm)
$g.DrawImage($b, (New-Object System.Drawing.Rectangle (2 * $w), 0, $w, $h), 0, 0, $b.Width, $b.Height, [System.Drawing.GraphicsUnit]::Pixel, $ia)
$f = New-Object System.Drawing.Font "Arial", 14
$g.DrawString("before $($Cut - 1)", $f, [System.Drawing.Brushes]::Blue, 4, 4)
$g.DrawString("after $Cut", $f, [System.Drawing.Brushes]::Blue, $w + 4, 4)
$g.DrawString("overlay", $f, [System.Drawing.Brushes]::Blue, 2 * $w + 4, 4)
$bm.Save($Out); $a.Dispose(); $b.Dispose()
"handoff -> $Out"
