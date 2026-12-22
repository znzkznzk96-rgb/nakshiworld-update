#include "bat.h"
#include <stdio.h>
#include <stdlib.h>
int main(int c,char**v){int part=atoi(v[1]);int iv=atoi(v[2]),rar=atoi(v[3]);
 int S[9][3]={{1,0,0},{1,3,0},{2,0,0},{2,3,0},{3,0,0},{3,3,0},{3,3,1},{3,3,2},{3,3,3}};
 for(int s=0;s<9;s++){if(s%2!=part)continue;for(int r=1;r<=60;r++){static unsigned char w[3375];static float T[3375];
  for(int k=0;k<3375;k++){int id[3]={k/225,k/15%15,k%15};U u[3];for(int i=0;i<3;i++)u[i]=(U){id[i],S[s][0],S[s][1],S[s][2],S[s][0]==3?rar:0,{iv,iv,iv}};double t;w[k]=battle(u,r,0,0,&t);T[k]=t;}
  fwrite(w,1,3375,stdout);fwrite(T,4,3375,stdout);}}
}
