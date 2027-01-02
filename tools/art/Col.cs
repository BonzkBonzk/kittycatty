using System; using System.Drawing; using System.Text;
public static class Col {
  static bool Ink(Color c){ return c.A>128 && (c.R-c.B)>70; }
  // for each column x: ink runs (y0-y1) within y range
  public static string Runs(string path, string xs, int ya, int yb){
    Bitmap b=new Bitmap(path); var sb=new StringBuilder();
    foreach(var s in xs.Split(',')){ int x=int.Parse(s); sb.Append("x="+x+":");
      int st=-1; for(int y=ya;y<=Math.Min(yb,b.Height-1);y++){ bool i=Ink(b.GetPixel(x,y)); if(i&&st<0)st=y; if(!i&&st>=0){sb.Append(" "+st+"-"+(y-1)); st=-1;} } if(st>=0)sb.Append(" "+st+"-end"); sb.Append("\n"); }
    return sb.ToString(); }
  public static string RowRuns(string path, string ys, int xa, int xb){
    Bitmap b=new Bitmap(path); var sb=new StringBuilder();
    foreach(var s in ys.Split(',')){ int y=int.Parse(s); sb.Append("y="+y+":");
      int st=-1; for(int x=xa;x<=Math.Min(xb,b.Width-1);x++){ bool i=Ink(b.GetPixel(x,y)); if(i&&st<0)st=x; if(!i&&st>=0){sb.Append(" "+st+"-"+(x-1)); st=-1;} } sb.Append("\n"); }
    return sb.ToString(); }
}
