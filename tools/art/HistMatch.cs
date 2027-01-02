using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class HistMatch {
  // class 1 = ink (rope outline), class 2 = inner-ear pink. Each class: per-channel histogram of src mapped onto ref's.
  static int Cls(float R,float G,float B,float A){ if(A<128) return 0; if(R>200 && G<212 && (R-G)>30 && B>=G-15 && B>130) return 2; if((R-B)>70 && G<215) return 1; return 0; }
  static byte[] Load(string p,out int w,out int h,out Bitmap bm,out BitmapData d){ bm=new Bitmap(p); w=bm.Width;h=bm.Height; d=bm.LockBits(new Rectangle(0,0,w,h),ImageLockMode.ReadWrite,PixelFormat.Format32bppArgb); byte[] px=new byte[d.Stride*h]; Marshal.Copy(d.Scan0,px,0,px.Length); return px; }
  public static string Run(string src,string refp,string dst){
    int w,h,rw,rh; Bitmap sb,rb; BitmapData sd,rd; byte[] s=Load(src,out w,out h,out sb,out sd); byte[] r=Load(refp,out rw,out rh,out rb,out rd);
    var hs=new double[3,3,256]; var hr=new double[3,3,256];
    for(int o=0;o<s.Length;o+=4){int c=Cls(s[o+2],s[o+1],s[o],s[o+3]); if(c==0)continue; for(int ch=0;ch<3;ch++) hs[c,ch,s[o+ch]]++;}
    for(int o=0;o<r.Length;o+=4){int c=Cls(r[o+2],r[o+1],r[o],r[o+3]); if(c==0)continue; for(int ch=0;ch<3;ch++) hr[c,ch,r[o+ch]]++;}
    var map=new byte[3,3,256]; string info="";
    for(int c=1;c<3;c++) for(int ch=0;ch<3;ch++){ double ts=0,tr=0; for(int v=0;v<256;v++){ts+=hs[c,ch,v];tr+=hr[c,ch,v];}
      if(ts==0||tr==0) { for(int v=0;v<256;v++) map[c,ch,v]=(byte)v; continue; }
      double cs=0; int j=0; double cr=hr[c,ch,0]/tr;
      for(int v=0;v<256;v++){ cs+=hs[c,ch,v]/ts; while(j<255 && cr<cs){ j++; cr+=hr[c,ch,j]/tr; } map[c,ch,v]=(byte)j; }
      info+="c"+c+"ch"+ch+" n="+ts+"/"+tr+"; "; }
    for(int o=0;o<s.Length;o+=4){int c=Cls(s[o+2],s[o+1],s[o],s[o+3]); if(c==0)continue; for(int ch=0;ch<3;ch++) s[o+ch]=map[c,ch,s[o+ch]];}
    Marshal.Copy(s,0,sd.Scan0,s.Length); sb.UnlockBits(sd); rb.UnlockBits(rd); sb.Save(dst,ImageFormat.Png); return info; }
}
