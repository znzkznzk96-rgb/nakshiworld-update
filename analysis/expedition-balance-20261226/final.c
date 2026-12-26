// 확정된 위력·대형 위에서 방마다 적 체력·공격만 맞춘다. 결과는 게임 표와 같은 자리수(유효 3자리)
#define LIB
#include "esf.c"
#include <omp.h>
static const int G[15][3]={{1,0,0},{1,1,0},{1,2,0},{1,3,0},{2,0,0},{2,1,0},{2,2,0},{2,3,0},{3,0,0},{3,1,0},{3,2,0},{3,3,0},{3,3,1},{3,3,2},{3,3,3}};
static const char*CN[10]={"지3","공1지2","공2지1","공3","방1지2","방1공1지1","방1공2","방2지1","방2공1","방3"};
static const char*NM[15]={"퍼치창","전기석궁","복어방패","붕어방패","등불아귀","날치검","미꾸라지","물빛치유","넙치방패","메기약사","잉어망치","메기방패","약초지기","쌍단검","초승달"};
static int TM[455][3],NT;static double WT[60],TT[60];
static int isboss(int r){int q=r%10;return q==2||q==4||q==6||q==9;}
typedef struct{double win,sec,w[15],comp[10],cn[10],hp;}S;
static double r3(double x){char t[32];sprintf(t,"%.3g",x);return atof(t);}
static S eval(int r,int g,int iv){S s;memset(&s,0,sizeof s);double n[15]={0},ts=0;int W[455];g=g<0?0:g>14?14:g;for(int k=0;k<NT;k++){int t[3]={TM[k][0],TM[k][1],TM[k][2]};order(t,G[g][0]);Res q=fight(t,G[g][0],G[g][1],G[g][2],iv,r,3);W[k]=q.win;s.win+=q.win;if(q.win){ts+=q.sec;s.hp+=q.hp;}int c=COMP(t);s.comp[c]+=q.win;s.cn[c]++;}
 s.sec=s.win?ts/s.win:999;s.hp=s.win?s.hp/s.win:0;s.win*=100.0/NT;for(int i=0;i<10;i++)s.comp[i]*=100.0/s.cn[i];
 for(int k=0;k<NT;k++){int c=COMP(TM[k]);for(int i=0;i<3;i++){n[TM[k][i]]++;s.w[TM[k][i]]+=100.0*W[k]-s.comp[c];}}for(int i=0;i<15;i++)s.w[i]/=n[i];return s;}
static int SG(int r){return r<6?ADV[r]:ADV[r]-1;}
static void solve(int r){double*A=&FOE_ATK[r],*H=&FOE_HP[r];for(int it=0;it<6;it++){double lo=*A*.25,hi=*A*4;for(int k=0;k<12;k++){*A=sqrt(lo*hi);if(eval(r,SG(r),4).win>WT[r])lo=*A;else hi=*A;}
  S s=eval(r,SG(r),4);double k=(TT[r]-18.9)/fmax(1,s.sec-18.9);k=fmin(3,fmax(.33,k));*H*=pow(k,.9);if(fabs(k-1)<.015)break;}
 *H=r3(*H);double lo=*A*.5,hi=*A*2;for(int k=0;k<14;k++){*A=sqrt(lo*hi);if(eval(r,SG(r),4).win>WT[r])lo=*A;else hi=*A;}
 if(r<4){lo=*A*.1;hi=*A*1.5;for(int k=0;k<14;k++){*A=sqrt(lo*hi);if(eval(r,SG(r),0).win>=99.99)lo=*A;else hi=*A;}*A=lo*(double[]){.75,.9,1.0,1.0}[r];}
 *A=r3(*A);}
int main(int c,char**v){init();omp_set_num_threads(2);for(int a=0;a<15;a++)for(int b=a+1;b<15;b++)for(int d=b+1;d<15;d++){TM[NT][0]=a;TM[NT][1]=b;TM[NT++][2]=d;}
 for(int r=0;r<60;r++){int q=r%10;WT[r]=q==9?52:isboss(r)?60:68;if(q==0)WT[r]=76;if(r>=50)WT[r]=(double[]){70,68,62,66,60,62,58,58,55,45}[q];if(r==4||r==5)WT[r]=r==4?96:97;
  double base=(double[]){66,84,94,102,110,116}[r/10];TT[r]=q==9?base*1.45:isboss(r)?base*1.22:base;if(r<10)TT[r]=(double[]){34,38,52,46,60,54,82,70,74,112}[r];}
 if(c>1&&atoi(v[1])){
#pragma omp parallel for schedule(dynamic,1)
  for(int r=0;r<atoi(v[1]);r++)solve(r);}
 printf("HP");for(int r=0;r<60;r++)printf(",%g",FOE_HP[r]);printf("\nATK");for(int r=0;r<60;r++)printf(",%g",FOE_ATK[r]);puts("");
 double sc[15][3]={{0}},cp[4][10]={{0}},cn[3]={0};puts("방 | 권장 | 그대로 | +1단계 | -1단계 | 시간 | 남은 체력");
 for(int r=0;r<60;r++){int g=ADV[r];S s=eval(r,g,4),u=eval(r,g+1,4),d=eval(r,g-1,4);printf("%d-%-2d %d성+%d%s  %3.0f%% %3.0f%% %3.0f%%  %3.0f초 %3.0f%%\n",r/10+1,r%10+1,G[g][0],G[g][1],G[g][2]?(char*[]){"","각1","각2","초월"}[G[g][2]]:"",s.win,u.win,g?d.win:-1,s.sec,s.hp);int t=G[g][0]-1;if(r>=4){cn[t]++;for(int i=0;i<15;i++)sc[i][t]+=s.w[i];for(int i=0;i<10;i++){cp[t][i]+=s.comp[i];cp[3][i]+=s.comp[i];}}}
 for(int i=0;i<10;i++)printf("%s\t%4.0f | %4.0f %4.0f %4.0f\n",CN[i],cp[3][i]/56,cp[0][i]/cn[0],cp[1][i]/cn[1],cp[2][i]/cn[2]);
 for(int i=0;i<15;i++)printf("%s\t%5.1f %5.1f %5.1f\n",NM[i],sc[i][0]/cn[0],sc[i][1]/cn[1],sc[i][2]/cn[2]);return 0;}
