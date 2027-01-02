using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices; using System.Collections.Generic;
// Fur fill colour of a drawing -> the walk cat's fill colour. Fill = opaque, light, low-saturation
// pixels (not the rope outline, not the pink inner ear). Each pixel is moved by the difference of the
// two fills' medians, weighted by how much "fill" it is (outline pixels are left alone).
public static class FillMatch {
  static byte[] Load(string p,out int w,out int h,out Bitmap bm,out BitmapData d){ bm=new Bitmap(p); w=bm.Width;h=bm.Height; d=bm.LockBits(new Rectangle(0,0,w,h),ImageLockMode.ReadWrite,PixelFormat.Format32bppArgb); byte[] px=new byte[d.Stride*h]; Marshal.Copy(d.Scan0,px,0,px.Length); return px; }
  static bool IsFill(byte b,byte g,byte r,byte a){ return a>250 && r>225 && g>205 && (r-b)<45 && !(r>200 && b>g); }
  static double[] Median(byte[] px){ var L=new List<int>[3]{new List<int>(),new List<int>(),new List<int>()};
    for(int o=0;o<px.Length;o+=16){ if(IsFill(px[o],px[o+1],px[o+2],px[o+3])){ L[0].Add(px[o]);L[1].Add(px[o+1]);L[2].Add(px[o+2]);} }
    var m=new double[3]; for(int c=0;c<3;c++){ L[c].Sort(); m[c]=L[c].Count>0?L[c][L[c].Count/2]:0; } return m; }
  public static string Run(string src,string refp,string dst){
    int w,h,rw,rh; Bitmap sb,rb; BitmapData sd,rd; var s=Load(src,out w,out h,out sb,out sd); var r=Load(refp,out rw,out rh,out rb,out rd);
    var ms=Median(s); var mr=Median(r);
    for(int o=0;o<s.Length;o+=4){ if(s[o+3]==0) continue;
      // fillness: 1 for light low-sat pixels, fading to 0 toward the outline colour
      double lum=(s[o]+s[o+1]+s[o+2])/3.0; double k=Math.Max(0,Math.Min(1,(lum-150)/60.0));
      if(s[o+2]>200 && s[o]>s[o+1]) k*=0.2; // pink ear
      for(int c=0;c<3;c++){ double v=s[o+c]+(mr[c]-ms[c])*k; s[o+c]=(byte)Math.Max(0,Math.Min(255,Math.Round(v))); } }
    Marshal.Copy(s,0,sd.Scan0,s.Length); sb.UnlockBits(sd); rb.UnlockBits(rd); sb.Save(dst,ImageFormat.Png);
    return string.Format("src fill BGR {0:0},{1:0},{2:0} -> ref {3:0},{4:0},{5:0}",ms[0],ms[1],ms[2],mr[0],mr[1],mr[2]); }
}
