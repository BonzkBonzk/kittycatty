using System; using System.Drawing;
public static class Ink {
  // stats of ink pixels (r-b>70) in rect: mean colour, and count; plus mean stroke run width along rows
  public static string Run(string p,int x0,int y0,int x1,int y1){
    Bitmap b=new Bitmap(p); double r=0,g=0,bl=0; int n=0; long runs=0, rl=0;
    for(int y=y0;y<y1;y++){ int st=-1; for(int x=x0;x<x1;x++){ var c=b.GetPixel(x,y); bool i=c.A>128&&(c.R-c.B)>70; if(i){r+=c.R;g+=c.G;bl+=c.B;n++; if(st<0)st=x;} else if(st>=0){ runs++; rl+=x-st; st=-1;} } }
    return string.Format("n={0} mean=({1:F0},{2:F0},{3:F0}) avgRowRun={4:F1}",n,r/n,g/n,bl/n,(double)rl/runs);
  }
}
