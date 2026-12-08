param(
  [string]$Dir,           # a render folder (from render.ps1)
  [int]$A, [int]$B,       # two frame numbers, e.g. the last frame before a picture swap and the first after
  [int]$CropX = 0, [int]$CropY = 0, [int]$CropW = 0, [int]$CropH = 0,
  [string]$Out
)
# Onion skin: frame A in red, frame B in blue, on top of each other. Where the two drawings agree the
# lines are dark; every red/blue fringe is a jump the eye will see at the swap.
# (PowerShell names are case-blind: never call a loop variable $x next to a parameter $X.)
$code = @'
using System; using System.Drawing; using System.Drawing.Imaging;
public static class Onion {
  public static void Run(string a, string b, int x0, int y0, int w, int h, string dst) {
    var fa = new Bitmap(a); var fb = new Bitmap(b);
    if (w == 0) { w = fa.Width; h = fa.Height; }
    var o = new Bitmap(w, h);
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
      var ca = fa.GetPixel(x + x0, y + y0); var cb = fb.GetPixel(x + x0, y + y0);
      int da = 255 - (ca.R + ca.G + ca.B) / 3, db = 255 - (cb.R + cb.G + cb.B) / 3;
      int r = Math.Max(0, 255 - db * 2), g = Math.Max(0, 255 - (da + db)), bb = Math.Max(0, 255 - da * 2);
      o.SetPixel(x, y, Color.FromArgb(r, g, bb)); }
    o.Save(dst, ImageFormat.Png); fa.Dispose(); fb.Dispose(); }
}
'@
if (-not ([System.Management.Automation.PSTypeName]'Onion').Type) { Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition $code }
[Onion]::Run(("$Dir\f{0:D8}.png" -f $A), ("$Dir\f{0:D8}.png" -f $B), $CropX, $CropY, $CropW, $CropH, $Out)
"onion -> $Out  (red = frame $A, blue = frame $B)"
