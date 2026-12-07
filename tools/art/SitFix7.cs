using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Collections.Generic;

public static class SitFix7 {
    static int W, H;
    static byte[] px;

    static float Ink(int i) { // how "stroke" a pixel is: 0 = cream/white, 1 = full stroke
        int b = px[i], g = px[i + 1], r = px[i + 2];
        float v = ((r - b) - 40f) / 130f; // cream ~33, stroke ~170+
        float l = (255f - g) / 120f;      // stroke g ~110, cream g ~240
        float k = Math.Min(v, l);
        return Math.Max(0f, Math.Min(1f, k));
    }

    public static void Run(string src, string dst, int fx0, int fy0, int fx1, int fy1, int radius, float darken, float mr, float mg, float mb) {
        Bitmap bmp = new Bitmap(src);
        Bitmap b32 = bmp.Clone(new Rectangle(0, 0, bmp.Width, bmp.Height), PixelFormat.Format32bppArgb);
        W = b32.Width; H = b32.Height;
        var bd = b32.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
        px = new byte[W * H * 4];
        Marshal.Copy(bd.Scan0, px, 0, px.Length);

        // 1. background flood fill
        bool[] bg = new bool[W * H];
        var q = new Queue<int>();
        Func<int, bool> white = k => { int i = k * 4; int b = px[i], g = px[i + 1], r = px[i + 2];
            return r > 236 && g > 232 && b > 222 && (r - b) < 22; };
        for (int x = 0; x < W; x++) { q.Enqueue(x); q.Enqueue((H - 1) * W + x); }
        for (int y = 0; y < H; y++) { q.Enqueue(y * W); q.Enqueue(y * W + W - 1); }
        while (q.Count > 0) {
            int k = q.Dequeue();
            if (bg[k] || !white(k)) continue;
            bg[k] = true;
            int x = k % W, y = k / W;
            if (x > 0) q.Enqueue(k - 1); if (x < W - 1) q.Enqueue(k + 1);
            if (y > 0) q.Enqueue(k - W); if (y < H - 1) q.Enqueue(k + W);
        }

        // 2. face: find non-cream components inside the rect that don't touch its border (eyes/nose/mouth), inpaint them
        {
            int rw = fx1 - fx0, rh = fy1 - fy0;
            bool[] nc = new bool[rw * rh]; int[] comp = new int[rw * rh];
            for (int y = 0; y < rh; y++) for (int x = 0; x < rw; x++) {
                int i = ((y + fy0) * W + x + fx0) * 4; int b = px[i], g = px[i + 1], r = px[i + 2];
                nc[y * rw + x] = !((r - b) < 50 && (r - b) > 18 && r > 238 && g > 220);
            }
            bool[] mask = new bool[W * H];
            int id = 0;
            for (int s0 = 0; s0 < rw * rh; s0++) {
                if (!nc[s0] || comp[s0] != 0) continue;
                id++; var st = new Stack<int>(); st.Push(s0); comp[s0] = id;
                var list = new List<int>(); bool touches = false;
                while (st.Count > 0) { int k = st.Pop(); list.Add(k); int x = k % rw, y = k / rw;
                    if (x == 0 || y == 0 || x == rw - 1 || y == rh - 1) touches = true;
                    int[] nb = { k - 1, k + 1, k - rw, k + rw };
                    for (int n = 0; n < 4; n++) { int kk = nb[n]; if (kk < 0 || kk >= rw * rh) continue;
                        if (n < 2 && (kk / rw) != y) continue;
                        if (nc[kk] && comp[kk] == 0) { comp[kk] = id; st.Push(kk); } } }
                if (touches || list.Count < 4) continue;
                foreach (int k in list) { int x = k % rw + fx0, y = k / rw + fy0;
                    for (int dy = -18; dy <= 18; dy++) for (int dx = -18; dx <= 18; dx++) if (dx * dx + dy * dy <= 324) mask[(y + dy) * W + x + dx] = true; }
            }
            for (int y = fy0 + 1; y < fy1 - 1; y++) for (int x = fx0 + 1; x < fx1 - 1; x++) mask[y * W + x] = true;
            // diffusion inpaint (Jacobi) on masked pixels
            for (int it = 0; it < 6000; it++)
                for (int y = fy0; y < fy1; y++) for (int x = fx0; x < fx1; x++) { int k = y * W + x; if (!mask[k]) continue;
                    int o = k * 4; for (int c = 0; c < 3; c++)
                        px[o + c] = (byte)((px[o - 4 + c] + px[o + 4 + c] + px[o - W * 4 + c] + px[o + W * 4 + c] + 2) / 4); }
        }
        for (int k = 0; k < W * H; k++) { if (bg[k]) continue; int o = k * 4; px[o] = (byte)(px[o] * 0.962f); px[o + 1] = (byte)(px[o + 1] * 0.99f); }
        for (int k = 0; k < W * H; k++) { if (bg[k]) continue; int o = k * 4; float e = Ink(o); if (e <= 0) continue;
            px[o + 2] = (byte)Math.Min(255f, px[o + 2] * (1 + (mr - 1) * e)); px[o + 1] = (byte)Math.Min(255f, px[o + 1] * (1 + (mg - 1) * e)); px[o] = (byte)Math.Min(255f, px[o] * (1 + (mb - 1) * e)); }
        // 3. thicken: grayscale dilation of ink; take colour of the inkiest pixel in an ellipse (wider along x+y diag keeps rope look)
        float[] ink = new float[W * H];
        for (int k = 0; k < W * H; k++) ink[k] = bg[k] ? 0f : Ink(k * 4);
        byte[] outp = (byte[])px.Clone();
        int r2 = radius * radius;
        for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
            int k = y * W + x;
            float best = ink[k]; int bi = k;
            for (int dy = -radius; dy <= radius; dy++) { int yy = y + dy; if (yy < 0 || yy >= H) continue;
                for (int dx = -radius; dx <= radius; dx++) { int xx = x + dx; if (xx < 0 || xx >= W) continue;
                    if (dx * dx + dy * dy > r2) continue;
                    float e = ink[yy * W + xx]; if (e > best) { best = e; bi = yy * W + xx; } } }
            int o = k * 4;
            if (best < 0.05f) { if (bg[k]) outp[o + 3] = 0; continue; }
            int s = bi * 4;
            // blend stroke colour over existing (cream) by ink strength; outside the cat use alpha
            float a = Math.Min(1f, best * 1.15f);
            for (int c = 0; c < 3; c++) {
                float sc = px[s + c] * (1f - darken);
                if (bg[k]) outp[o + c] = (byte)sc;
                else outp[o + c] = (byte)(px[o + c] * (1 - a) + sc * a);
            }
            outp[o + 3] = bg[k] ? (byte)(255 * a) : (byte)255;
        }
        Marshal.Copy(outp, 0, bd.Scan0, outp.Length);
        b32.UnlockBits(bd);
        b32.Save(dst, ImageFormat.Png);
    }
}
