#include "bat2.h"
#include <stdio.h>
#include <stdlib.h>
/* per-wall inclusion per soldier */
int main(int c,char**v){KA=atof(v[1]);FIX=atoi(v[2]);PM=atof(v[3]);int P[9][5]={{7,1,0,0},{10,1,3,0},{17,2,0,0},{20,2,3,0},{30,3,3,0},{40,3,3,0},{45,3,3,1},{50,3,3,2},{60,3,3,3}};
 printf("ATK x%.2f fix%d\n",KA,FIX);for(int q=0;q<9;q++){int inc[15]={0},tot=0,n0=0,n3=0,n111=0;for(int a=0;a<15;a++)for(int b=a+1;b<15;b++)for(int d=b+1;d<15;d++){int id[3]={a,b,d},pm[6][3]={{0,1,2},{0,2,1},{1,0,2},{1,2,0},{2,0,1},{2,1,0}},w=0;for(int k=0;k<6&&!w;k++){U u[3];for(int i=0;i<3;i++)u[i]=(U){id[pm[k][i]],P[q][1],P[q][2],P[q][3],0,{4,4,4}};double t;w=battle(u,P[q][0],0,0,&t);}
  if(w){tot++;int s=0,at=0;for(int i=0;i<3;i++){inc[id[i]]++;s+=ROLE[id[i]]==2;at+=ROLE[id[i]]==0;}n0+=s==0;n3+=s==3;n111+=(s==1&&at==1);}}
  printf(" %d-%d tot%3d 무지원%2d 정석%3d 지3 %d | 포함%%",(P[q][0]-1)/10+1,(P[q][0]-1)%10+1,tot,n0,n111,n3);static const char*N[15]={"퍼치","석궁","복어","붕어","아귀","날치","미꾸","치유","넙치","약사","망치","메기","약초","단검","초승"};for(int i=0;i<15;i++)printf(" %s%d",N[i],inc[i]*100/91);puts("");}}
