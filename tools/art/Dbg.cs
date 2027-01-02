using System; using System.Drawing; using System.Drawing.Imaging;
public static class Dbg {
  // pts: "x,y;x,y" labelled dots ; polys: "x,y x,y ...|x,y ..." outlines
  public static void Run(string src, string dst, string pts, string polys){
    Bitmap b=new Bitmap(src); Bitmap o=new Bitmap(b.Width,b.Height);
    using(Graphics g=Graphics.FromImage(o)){ g.Clear(Color.White); g.DrawImage(b,0,0,b.Width,b.Height);
      var pen=new Pen(Color.Blue,3);
      foreach(var pl in polys.Split('|')){ if(pl.Trim()=="")continue; var ps=pl.Trim().Split(' '); var arr=new PointF[ps.Length]; for(int i=0;i<ps.Length;i++){var q=ps[i].Split(','); arr[i]=new PointF(float.Parse(q[0]),float.Parse(q[1]));} g.DrawPolygon(pen,arr);} 
      var f=new Font("Arial",14,FontStyle.Bold);
      foreach(var p in pts.Split(';')){ var q=p.Split(','); float x=float.Parse(q[1]),y=float.Parse(q[2]); g.FillEllipse(Brushes.Red,x-6,y-6,12,12); g.DrawString(q[0],f,Brushes.DarkGreen,x+6,y-8);} }
    o.Save(dst,ImageFormat.Png);}
}
