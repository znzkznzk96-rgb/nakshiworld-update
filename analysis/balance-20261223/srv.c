#include "bat.h"
#include <stdio.h>
/* line: r mode pa pb n (id star lv aw rar iv0 iv1 iv2)*n ; mode0 any lineup, mode1 방-공-지 only */
int main(){int r,m,n;double pa,pb;setvbuf(stdout,0,_IOLBF,0);
 while(scanf("%d %d %lf %lf %d",&r,&m,&pa,&pb,&n)==5){U u[16];for(int i=0;i<n;i++)scanf("%d %d %d %d %d %d %d %d",&u[i].id,&u[i].star,&u[i].lv,&u[i].aw,&u[i].rar,&u[i].iv[0],&u[i].iv[1],&u[i].iv[2]);
  int w=0,bi=-1,bj=-1,bk=-1;double bt=0;for(int i=0;i<n;i++)for(int j=0;j<n;j++)for(int k=0;k<n;k++){if(i==j||j==k||i==k)continue;if(m==1&&!(ROLE[u[i].id]==1&&ROLE[u[j].id]==0&&ROLE[u[k].id]==2))continue;U x[3]={u[i],u[j],u[k]};double t;int q=battle(x,r,pa,pb,&t);if(q>w||(q==w&&(w?t<bt:t>bt))){w=q;bt=t;bi=i;bj=j;bk=k;}}
  printf("%d %.1f %d %d %d\n",w,bt,bi,bj,bk);fflush(stdout);}
}
