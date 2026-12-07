using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Contrast {
  // ink pixels: c' = M + (c - M) * k, weighted by ink strength e (0..1), so fur fill is untouched
  public static void Run(string src, string dst, float Mr, float Mg, float Mb, float k){
    Bitmap b=new Bitmap(src); var r=new Rectangle(0,0,b.Width,b.Height);
    var d=b.LockBits(r,ImageLockMode.ReadWrite,PixelFormat.Format32bppArgb); int n=d.Stride*b.Height; byte[] px=new byte[n]; Marshal.Copy(d.Scan0,px,0,n);
    for(int o=0;o<n;o+=4){ if(px[o+3]<10) continue; float B=px[o],G=px[o+1],R=px[o+2];
      float e=Math.Max(0f,Math.Min(1f,Math.Min(((R-B)-40f)/130f,(255f-G)/120f))); if(e<=0) continue;
      float kk=1+(k-1)*e;
      px[o+2]=(byte)Math.Max(0,Math.Min(255,Mr+(R-Mr)*kk)); px[o+1]=(byte)Math.Max(0,Math.Min(255,Mg+(G-Mg)*kk)); px[o]=(byte)Math.Max(0,Math.Min(255,Mb+(B-Mb)*kk)); }
    Marshal.Copy(px,0,d.Scan0,n); b.UnlockBits(d); b.Save(dst,ImageFormat.Png);}
}
