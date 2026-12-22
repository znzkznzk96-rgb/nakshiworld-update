#include "bat2.h"
#include <stdio.h>
#include <stdlib.h>
int main(int c,char**v){KA=atof(v[1]);FIX=atoi(v[2]);PM=atof(v[3]);int S[9][3]={{1,0,0},{1,3,0},{2,0,0},{2,3,0},{3,0,0},{3,3,0},{3,3,1},{3,3,2},{3,3,3}};
 int R[]={5,7,8,9,10,13,15,17,19,20,23,25,30,35,40,45,50,53,55,60};for(int q=0;q<20;q++){printf("%d-%-2d",(R[q]-1)/10+1,(R[q]-1)%10+1);for(int s=0;s<9;s++){int t0=0;for(int a=0;a<15;a++)for(int b=a+1;b<15;b++)for(int d=b+1;d<15;d++){int id[3]={a,b,d},pm[6][3]={{0,1,2},{0,2,1},{1,0,2},{1,2,0},{2,0,1},{2,1,0}},w=0;for(int k=0;k<6&&!w;k++){U u[3];for(int i=0;i<3;i++)u[i]=(U){id[pm[k][i]],S[s][0],S[s][1],S[s][2],0,{4,4,4}};double t;w=battle(u,R[q],0,0,&t);}t0+=w;}printf(" %4d",t0*100/455);}puts("");}}
