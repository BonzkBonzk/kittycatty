using System;
using System.Drawing;
using System.Drawing.Imaging;

public static class Overlay {
    static Rectangle BBox(Bitmap b) {
        int x0 = b.Width, y0 = b.Height, x1 = 0, y1 = 0;
        for (int y = 0; y < b.Height; y += 2) for (int x = 0; x < b.Width; x += 2) {
            Color c = b.GetPixel(x, y);
            bool ink = c.A > 128 && (c.R - c.B) > 60;
            if (ink) { if (x < x0) x0 = x; if (y < y0) y0 = y; if (x > x1) x1 = x; if (y > y1) y1 = y; }
        }
        return Rectangle.FromLTRB(x0, y0, x1, y1);
    }
    // draw each image's ink in a colour, both scaled to the same height, feet aligned, left aligned
    public static string Run(string a, string b, string dst) {
        Bitmap A = new Bitmap(a), B = new Bitmap(b);
        Rectangle ra = BBox(A), rb = BBox(B);
        int H = 900; float sa = H / (float)ra.Height, sb = H / (float)rb.Height;
        int W = (int)Math.Max(ra.Width * sa, rb.Width * sb) + 40;
        Bitmap o = new Bitmap(W, H + 40);
        using (Graphics g = Graphics.FromImage(o)) g.Clear(Color.White);
        Action<Bitmap, Rectangle, float, Color> draw = (src, r, s, col) => {
            for (int y = 0; y < H; y++) for (int x = 0; x < W - 40; x++) {
                int sx = r.X + (int)(x / s), sy = r.Y + (int)(y / s);
                if (sx >= src.Width || sy >= src.Height || sx > r.Right) continue;
                Color c = src.GetPixel(sx, sy);
                if (c.A > 128 && (c.R - c.B) > 60) {
                    Color e = o.GetPixel(x + 20, y + 20);
                    if (e.R == 255 && e.G == 255 && e.B == 255) o.SetPixel(x + 20, y + 20, col);
                    else o.SetPixel(x + 20, y + 20, Color.Black);
                }
            }
        };
        draw(A, ra, sa, Color.FromArgb(40, 90, 230));
        draw(B, rb, sb, Color.FromArgb(230, 50, 40));
        o.Save(dst, ImageFormat.Png);
        return ra + " / " + rb + " aspect " + (ra.Width / (float)ra.Height) + " vs " + (rb.Width / (float)rb.Height);
    }
}
