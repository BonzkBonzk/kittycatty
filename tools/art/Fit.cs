using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;

public static class Fit {
    static bool[] Mask(Bitmap b, int W, int H) {
        // alpha mask at given size
        Bitmap s = new Bitmap(W, H);
        using (Graphics g = Graphics.FromImage(s)) { g.InterpolationMode = InterpolationMode.Bilinear; g.DrawImage(b, 0, 0, W, H); }
        bool[] m = new bool[W * H];
        for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) m[y * W + x] = s.GetPixel(x, y).A > 128;
        return m;
    }
    // find scale s and offset (dx,dy) so that new image (src) drawn at s, offset matches old (ref) mask best. Work at 1/4 res.
    public static string Find(string refPath, string srcPath, float s0, float s1, int ox0, int ox1, int oy0, int oy1) {
        Bitmap R = new Bitmap(refPath), S = new Bitmap(srcPath);
        int q = 4;
        int RW = R.Width / q, RH = R.Height / q;
        bool[] rm = Mask(R, RW, RH);
        double best = -1; string res = "";
        for (float s = s0; s <= s1 + 1e-6; s += 0.004f) {
            int SW = (int)(S.Width * s / q), SH = (int)(S.Height * s / q);
            bool[] sm = Mask(S, SW, SH);
            for (int oy = oy0; oy <= oy1; oy += 4) for (int ox = ox0; ox <= ox1; ox += 4) {
                int inter = 0, uni = 0;
                for (int y = 0; y < RH; y++) for (int x = 0; x < RW; x++) {
                    int sx = x - ox / q, sy = y - oy / q;
                    bool a = rm[y * RW + x];
                    bool b = sx >= 0 && sy >= 0 && sx < SW && sy < SH && sm[sy * SW + sx];
                    if (a && b) inter++; if (a || b) uni++;
                }
                double iou = inter / (double)uni;
                if (iou > best) { best = iou; res = "s=" + s + " ox=" + ox + " oy=" + oy + " iou=" + iou.ToString("F4"); }
            }
        }
        return res;
    }
    public static void Place(string srcPath, string dst, float s, int ox, int oy, int W, int H) {
        Bitmap S = new Bitmap(srcPath);
        Bitmap o = new Bitmap(W, H, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(o)) {
            g.Clear(Color.Transparent);
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.DrawImage(S, new RectangleF(ox, oy, S.Width * s, S.Height * s));
        }
        o.Save(dst, ImageFormat.Png);
    }
}
