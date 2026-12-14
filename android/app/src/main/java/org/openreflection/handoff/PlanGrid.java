package org.openreflection.handoff;
import java.time.YearMonth;
final class PlanGrid {
 static int offset(YearMonth month){return month.atDay(1).getDayOfWeek().getValue()-1;}
 static int[][] tiles(int count,int variant,int margin,int gap){
  if(count<1||count>12)throw new IllegalArgumentException();
  int[][] result=new int[count][4];
  int top=margin,left=margin,start=0;
  if(count>1&&variant==1){
   int bottom=count<=4?805:604;
   result[0]=new int[]{left,top,1200-margin,bottom};top=bottom+gap;start=1;
  }
  int n=count-start,rows=Math.min(n,(int)Math.round(Math.sqrt(n*(1600.-top-margin)/(1200.-2*margin))));
  if(variant==2)rows=Math.min(n,count<5?1:count<9?2:3);
  if(variant==1&&n<=3)rows=1;
  int at=start;
  for(int i=0;i<rows;i++){
   int columns=n/rows+(i<n%rows?1:0);
   int w=1200-2*margin-gap*(columns-1),h=1600-top-margin-gap*(rows-1);
   for(int j=0;j<columns;j++)result[at++]=new int[]{left+j*w/columns+j*gap,top+i*h/rows+i*gap,
    left+(j+1)*w/columns+j*gap,top+(i+1)*h/rows+i*gap};
  }
  return result;
 }
}
