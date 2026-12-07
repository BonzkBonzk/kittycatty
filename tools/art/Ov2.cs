using System;
using System.Drawing;
using System.Drawing.Imaging;

public static class Ov2 {
    // same-size overlay: blue = A ink, red = B ink, black = both
    public static void Run(string a, string b, string dst) {
        Bitmap A = new Bitmap(a), B = new Bitmap(b);
        Bitmap o = new Bitmap(A.Width, A.Height);
        for (int y = 0; y < A.Height; y++) for (int x = 0; x < A.Width; x++) {
            Color ca = A.GetPixel(x, y);
            Color cb = (x < B.Width && y < B.Height) ? B.GetPixel(x, y) : Color.Transparent;
            bool ia = ca.A > 128 && (ca.R - ca.B) > 70, ib = cb.A > 128 && (cb.R - cb.B) > 70;
            o.SetPixel(x, y, ia && ib ? Color.Black : ia ? Color.FromArgb(40, 90, 230) : ib ? Color.FromArgb(230, 50, 40) : Color.White);
        }
        o.Save(dst, ImageFormat.Png);
    }
}
