// 가상 손님이 묻는 탐험 결과: 줄마다 "방 방식 펫공격 펫보스 수 (번호 성급 훈련 각성 희귀 개체3)…" → "이김 초 앞 중 뒤". 인자는 규칙 리비전(2 옛것, 3 새것)
#define LIB
#include "esp.c"
typedef struct{int id,star,lv,aw,rar,iv[3];}U;
static void mk(F*f,U*u){memset(f,0,sizeof *f);const int*v=SOL[u->id][u->star-1];double bn=(u->star==3?(double[]){1.0,1.04,1.08}[u->rar]:1.0)*TRAIN[u->lv]*AWK[u->aw],rm=ROLE[u->id]==0?1.10:1.0;
 double hp=v[0],at=v[1];if(OLD_&&u->star==3){if(ROLE[u->id]==0)at=round(at/2.0);if(ROLE[u->id]==2)hp=round(hp/1.15);}
 f->id=u->id;f->star=u->star;f->hp=f->max=R(R(hp*(1+u->iv[0]/100.0)*bn)*rm);f->atk=R(R(at*(1+u->iv[1]/100.0)*bn)*(1+PA));f->def=R(R(v[2]*(1+u->iv[2]/100.0)*bn)*rm);}
static int go(U*x,int r,int rev,double*t){B b;memset(&b,0,sizeof b);b.rev=rev;int ids[3];for(int i=0;i<3;i++){mk(&b.f[i],&x[i]);ids[i]=x[i].id;}
 int cp=COMP(ids);b.take=1;if(rev>=3){if(cp<4)b.take=FTAKE[cp];if(cp>=7)for(int i=0;i<3;i++)b.f[i].atk=R(b.f[i].atk*FATK[cp==9?2:cp-7]);}
 *t=0;for(int e=0;e<3;e++){enc(&b,r,e);while(!b.phase&&b.t<600)step(&b);*t+=b.t+6.3;if(b.phase!=1)return 0;}return 1;}
int main(int c,char**v){init();int rev=c>1?atoi(v[1]):3;OLD_=rev<3;int r,m,n;setvbuf(stdout,0,_IOLBF,0);
 while(scanf("%d %d %lf %lf %d",&r,&m,&PA,&PB,&n)==5){U u[16];for(int i=0;i<n;i++)scanf("%d %d %d %d %d %d %d %d",&u[i].id,&u[i].star,&u[i].lv,&u[i].aw,&u[i].rar,&u[i].iv[0],&u[i].iv[1],&u[i].iv[2]);
  int w=0,bi=-1,bj=-1,bk=-1;double bt=0;for(int i=0;i<n;i++)for(int j=0;j<n;j++)for(int k=0;k<n;k++){if(i==j||j==k||i==k)continue;if(m==1&&!(ROLE[u[i].id]==0&&ROLE[u[j].id]==1&&ROLE[u[k].id]==2))continue;U x[3]={u[i],u[j],u[k]};double t;int q=go(x,r-1,rev,&t);if(q>w||(q==w&&(w?t<bt:t>bt))||bi<0){w=q;bt=t;bi=i;bj=j;bk=k;}}
  printf("%d %.1f %d %d %d\n",w,bt,bi,bj,bk);fflush(stdout);}
}
