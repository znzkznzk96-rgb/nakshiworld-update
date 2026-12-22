#include "bat2.h"
#include <stdio.h>
#include <stdlib.h>
int main(int c,char**v){KA=atof(v[1]);KH=atof(v[2]);KD=atof(v[3]);KP=atof(v[4]);FIX=atoi(v[5]);double AR=c>6?atof(v[6]):1;
 int P[8][5]={{10,1,3,0},{20,2,3,0},{30,3,3,0},{40,3,3,0},{40,3,3,1},{50,3,3,2},{60,3,3,3},{7,1,0,0}};
 printf("atk%.2f hp%.2f def%.2f sup%.2f fix%d |",KA,KH,KD,KP,FIX);
 for(int q=0;q<7;q++){int pat[10]={0},tot=0;int n0=0,n2=0,n3=0,nda=0,na2=0;for(int a=0;a<15;a++)for(int b=a+1;b<15;b++)for(int d=b+1;d<15;d++){int id[3]={a,b,d},pm[6][3]={{0,1,2},{0,2,1},{1,0,2},{1,2,0},{2,0,1},{2,1,0}},w=0;for(int k=0;k<6&&!w;k++){U u[3];for(int i=0;i<3;i++)u[i]=(U){id[pm[k][i]],P[q][1],P[q][2],P[q][3],0,{4,4,4}};double t;w=battle(u,P[q][0],0,0,&t);}
   if(w){tot++;int s=0,at=0;for(int i=0;i<3;i++){s+=ROLE[id[i]]==2;at+=ROLE[id[i]]==0;}if(s==0)n0++;if(s==3)n3++;if(s==1&&at==1)nda++;if(at>=2)na2++;}}
  printf(" %d-10:%2d%%(무지원%d/120 정석%d/125 공2+%d/110 지3 %d/10)",(P[q][0]-1)/10+1,tot*100/455,n0,nda,na2,n3);}
 puts("");}
