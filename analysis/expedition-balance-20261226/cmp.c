// 지금 규칙(리비전 2)에서 이기던 팀이 새 규칙에서도 이기는가: 방×성장마다
#define LIB
#include "esf.c"
#include <omp.h>
static const int G[15][3]={{1,0,0},{1,1,0},{1,2,0},{1,3,0},{2,0,0},{2,1,0},{2,2,0},{2,3,0},{3,0,0},{3,1,0},{3,2,0},{3,3,0},{3,3,1},{3,3,2},{3,3,3}};
int main(int c,char**v){init();FILE*f=fopen(v[1],"r");char t[8192];fgets(t,8192,f);char*p=t+2;for(int i=0;i<60;i++)FOE_HP[i]=strtod(p+1,&p);fgets(t,8192,f);p=t+3;for(int i=0;i<60;i++)FOE_ATK[i]=strtod(p+1,&p);fclose(f);
 static int TM[455][3];int NT=0;for(int a=0;a<15;a++)for(int b=a+1;b<15;b++)for(int d=b+1;d<15;d++){TM[NT][0]=a;TM[NT][1]=b;TM[NT++][2]=d;}
 static int W[2][60][15][455];
#pragma omp parallel for schedule(dynamic,1)
 for(int r=0;r<60;r++)for(int g=0;g<15;g++){if(abs(g-ADV[r])>3)continue;for(int k=0;k<455;k++){int t[3]={TM[k][0],TM[k][1],TM[k][2]};order(t,G[g][0]);W[0][r][g][k]=fight(t,G[g][0],G[g][1],G[g][2],4,r,2).win;W[1][r][g][k]=fight(t,G[g][0],G[g][1],G[g][2],4,r,3).win;}}
 puts("방 권장 | 성장 -3..+3: 옛 승률/새 승률(옛날엔 이겼는데 이제 지는 팀 %)");for(int r=0;r<60;r++){printf("%d-%-2d %2d |",r/10+1,r%10+1,ADV[r]);for(int d=-3;d<=3;d++){int g=ADV[r]+d;if(g<0||g>14){printf("      -       ");continue;}int a=0,b=0,l=0;for(int k=0;k<455;k++){a+=W[0][r][g][k];b+=W[1][r][g][k];l+=W[0][r][g][k]&&!W[1][r][g][k];}printf(" %3.0f/%3.0f(%2.0f) ",a/4.55,b/4.55,l/4.55);}puts("");}
}
