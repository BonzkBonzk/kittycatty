using System; using System.Drawing; using System.Drawing.Imaging; using System.Drawing.Drawing2D;
public static class Side {
  // draw a (already placed, 1:1) and b scaled by s with its ground row gb mapped to ground y g, b's left at xb
  public static void Run(string a, string b, float s, int gb, int g, int xb, int W, string dst){
    Bitmap A=new Bitmap(a), B=new Bitmap(b); Bitmap o=new Bitmap(W, A.Height);
    using(Graphics q=Graphics.FromImage(o)){ q.Clear(Color.White); q.DrawImage(A,0,0,A.Width,A.Height);
      q.InterpolationMode=InterpolationMode.HighQualityBicubic;
      q.DrawImage(B,new RectangleF(xb, g-gb*s, B.Width*s, B.Height*s));
      var pen=new Pen(Color.Blue,1); q.DrawLine(pen,0,g,W,g); }
    o.Save(dst,ImageFormat.Png);}
}
