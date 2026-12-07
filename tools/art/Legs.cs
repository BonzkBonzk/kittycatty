using System;
using System.Drawing;
using System.Text;

public static class Legs {
    static bool Ink(Color c) { return c.A > 128 && (c.R - c.B) > 70; }
    static bool Solid(Color c) { return c.A > 128; }
    // for each x-range: lowest solid pixel (foot), and the leg's left/right outline at several heights
    public static string Run(string path, string ranges) {
        Bitmap b = new Bitmap(path);
        var sb = new StringBuilder();
        foreach (var r in ranges.Split(';')) {
            var p = r.Split(','); int x0 = int.Parse(p[0]), x1 = int.Parse(p[1]);
            int foot = 0, fx = 0;
            for (int x = x0; x <= x1; x++) for (int y = b.Height - 1; y > 0; y--) if (Solid(b.GetPixel(x, y))) { if (y > foot) { foot = y; fx = x; } break; }
            sb.Append("range " + x0 + "-" + x1 + ": foot y=" + foot + " at x=" + fx + "\n");
            foreach (int dy in new int[] { 10, 40, 80, 120, 160 }) {
                int y = foot - dy; int L = -1, R = -1;
                for (int x = x0; x <= x1; x++) if (Solid(b.GetPixel(x, y))) { if (L < 0) L = x; R = x; }
                sb.Append("   y=" + y + " solid " + L + ".." + R + "\n");
            }
        }
        return sb.ToString();
    }
}
