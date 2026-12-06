param(
  [string]$Dir,                     # a render folder (from render.ps1)
  [int[]]$Frames,                   # frame numbers to show
  [int]$X = 0, [int]$Y = 0, [int]$W = 0, [int]$H = 0,   # crop of the screen (0 = whole frame)
  [double]$Scale = 0.5,
  [int]$Cols = 6,
  [string]$Out
)
# Contact sheet: chosen frames side by side, each labelled "frame (seconds)".
# Use it for a whole action (every few frames), for the frames around a picture swap (cut-1, cut, cut+1),
# and zoomed in on joints (small crop, Scale 1.5-2).
Add-Type -AssemblyName System.Drawing
$first = [System.Drawing.Image]::FromFile(("$Dir\f{0:D8}.png" -f $Frames[0]))
if ($W -le 0) { $W = $first.Width - $X }
if ($H -le 0) { $H = $first.Height - $Y }
$first.Dispose()
$tw = [int]($W * $Scale); $th = [int]($H * $Scale); $rows = [math]::Ceiling($Frames.Count / $Cols)
$bm = New-Object System.Drawing.Bitmap ($tw * [math]::Min($Cols, $Frames.Count)), ($th * $rows)
$g = [System.Drawing.Graphics]::FromImage($bm); $g.Clear([System.Drawing.Color]::Black)
$g.InterpolationMode = 'HighQualityBicubic'
$f = New-Object System.Drawing.Font "Arial", 16
$i = 0
foreach ($fr in $Frames) {
  $im = [System.Drawing.Image]::FromFile(("$Dir\f{0:D8}.png" -f $fr))
  $dx = ($i % $Cols) * $tw; $dy = [math]::Floor($i / $Cols) * $th
  $g.DrawImage($im, (New-Object System.Drawing.Rectangle $dx, $dy, $tw, $th), (New-Object System.Drawing.Rectangle $X, $Y, $W, $H), [System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawString(("{0} ({1:N2}s)" -f $fr, (($fr - 1) / 20.0)), $f, [System.Drawing.Brushes]::Blue, $dx + 4, $dy + 4)
  $im.Dispose(); $i++
}
$bm.Save($Out)
"sheet -> $Out"
