// 탐험 전투(tier_skills.gd 리비전 3)를 그대로 옮긴 빠른 모의. 0.1초 한 걸음
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include "data.h"
#define TICK 1.5
#define POWER 0.2
enum{THORNS,VEIL,MIRROR,PARRY,REGEN,HERB,POISON,FOG,IMBUE,RATK,RDEF,SEAL};
typedef struct{int kind,src,tgt;double until,next,value,cap,counter,ratio,pdur;}Eff;
typedef struct{int key,src;double left,until,burst;}Lay;
typedef struct{int id,star,hp,max,atk,def,shield,casts;double ready,base,prev,hot_used,imbue;int hot_sec,nl;Lay L[6];double dmg,heal,ward;}F;
typedef struct{double take;F f[3];int ehp,emax,eatk,edef,boss,idx,phase,rev,ticks,turns,charge,smashes,breaks;double t,normal,ready,delay,stun,immune;Eff e[64];int ne;}B;
static double TATK[3]={1,1,1},AHP[3]={1,1,1},SHP[3]={1,1,1};
static double CATK[10],CTAKE[10],TAKE=1;static int COMP(const int*t);
static double MOD[15][3];   // 병사별 위력 보정(실험용): [id][0]=기술 위력
static double AIDP[15];
static double PB=0,PA=0;static int OLD_=0;
static int R(double x){return (int)round(x);}
static int dmg(double a,double d){int v=R(a*POWER*100.0/(100.0+fmax(0,d)));return v<1?1:v;}
static double stat(B*b,int kind,double v){double r=0;for(int i=0;i<b->ne;i++)if(b->e[i].kind==kind&&b->e[i].until>b->t)r=fmax(r,b->e[i].value);if(r>0)r=fmax(r,v*.40);return v-fmin(v*.40,r);}
static void hit(B*b,F*f,double p,double ign,int raw){double d=raw?0:stat(b,RDEF,b->edef)*(1-ign);int a=R(p*100.0/(100.0+fmax(0,d)));if(a<1)a=1;if(PB>0&&b->boss){a=R(a*(1+PB));if(a<1)a=1;}if(a>b->ehp)a=b->ehp;b->ehp-=a;f->dmg+=a;}
static void eff(B*b,int kind,int src,int tgt,double dur,double val,Eff x){Eff e=x;e.kind=kind;e.src=src;e.tgt=tgt;e.until=b->t+dur;e.next=b->t+1.0;e.value=val;int n=0;for(int i=0;i<b->ne;i++){Eff*v=&b->e[i];if(v->kind==kind&&v->tgt==tgt&&(!(kind==RATK||kind==RDEF)||v->src==src))continue;b->e[n++]=*v;}b->ne=n;if(b->ne<64)b->e[b->ne++]=e;}
static void sync_(F*f){double lost=fmax(0,f->prev-f->shield),bs=fmin(f->base,lost);f->base-=bs;lost-=bs;for(int i=0;i<f->nl;i++){double k=fmin(f->L[i].left,lost);f->L[i].left-=k;lost-=k;}if(f->shield>f->prev)f->base+=f->shield-f->prev;f->prev=f->shield;}
static void reb(F*f){double t=f->base;for(int i=0;i<f->nl;i++)t+=f->L[i].left;int a=R(f->max*.35),c=R(t);f->shield=a<c?a:c;f->prev=f->shield;}
static void ward(B*b,int s,int t,double am,double dur,double burst){F*f=&b->f[s],*q=&b->f[t];sync_(q);int key=f->id*10+f->star,n=0;for(int i=0;i<q->nl;i++)if(q->L[i].key!=key)q->L[n++]=q->L[i];q->nl=n;reb(q);double ad=fmax(0,fmin(am,q->max*.35-q->shield));q->L[q->nl++]=(Lay){key,s,ad,b->t+dur,burst};f->ward+=R(ad);reb(q);}
static void heal(B*b,F*f,F*t,double am,int hot){if(t->hp<=0)return;double lim=t->max*.30;if(hot){int s=(int)floor(b->t+.0001);if(t->hot_sec!=s){t->hot_sec=s;t->hot_used=0;}lim=fmax(0,t->max*.05-t->hot_used);}int a=(int)floor(fmin(am,lim));if(a<0)a=0;if(a>t->max-t->hp)a=t->max-t->hp;t->hp+=a;f->heal+=a;if(hot)t->hot_used+=a;}
static double pw(F*f){int i=f->id;if(i==4||i==9)return AIDP[i];if(i==6||i==7||i==12)return AIDP[i];return 1.0;}
static int cast(B*b,int s){F*f=&b->f[s];int a[3],n=0;for(int i=0;i<3;i++)if(b->f[i].hp>0)a[n++]=i;if(!n||b->ehp<=0)return 0;int fr=a[0],w=a[0];for(int i=1;i<n;i++)if((double)b->f[a[i]].hp/b->f[a[i]].max<(double)b->f[w].hp/b->f[w].max)w=a[i];F*T=&b->f[w];int id=f->id,hi=f->star==3;double m=b->rev>=3?MIGHT[f->star-1][id]:pw(f);double dm=b->rev>=3?m:1;double atk=f->atk*m,def=f->def*dm,hp=f->max*m;Eff Z={0};
 if(f->star==1){if((id==6||id==7)&&T->hp==T->max)return 0;if(id==8&&b->f[fr].hp==b->f[fr].max)return 0;
  switch(id){case 0:hit(b,f,atk,0,0);heal(b,f,f,hp*.03,0);break;case 1:hit(b,f,atk*1.5,0,0);break;case 2:Z.pdur=3;eff(b,THORNS,s,fr,4,atk*.08,Z);break;case 3:ward(b,s,fr,hp*.08,4,0);break;case 4:eff(b,IMBUE,s,-1,3,atk*.20,Z);break;case 5:hit(b,f,atk*.60,0,0);hit(b,f,atk*.60,0,0);break;case 6:eff(b,REGEN,s,w,4,hp*.015,Z);break;case 7:heal(b,f,T,atk*1.2,0);break;case 8:heal(b,f,&b->f[fr],hp*.08,0);break;case 9:hit(b,f,atk*.8,0,0);eff(b,RATK,s,-1,4,atk*.08,Z);break;case 10:hit(b,f,atk*1.5,.25,0);break;case 11:Z.counter=atk*.6+def;eff(b,PARRY,s,fr,4,def*1.5,Z);break;case 12:ward(b,s,fr,atk*1.2,4,0);break;case 13:eff(b,POISON,s,-1,4,atk*.15,Z);break;case 14:Z.ratio=.5;eff(b,MIRROR,s,fr,3,def*.8,Z);break;}f->casts++;return 1;}
 if((id==6||id==7||id==12)&&T->hp==T->max)return 0;
 switch(id){
 case 0:if(hi)hit(b,f,atk*3.4,.5,0);else for(int i=0;i<2;i++)hit(b,f,atk*.9,0,0);break;
 case 1:if(hi){hit(b,f,atk*4.2,0,0);if(b->t>=b->immune){double d=b->idx==2?.5:1.0;b->stun=d;b->immune=b->t+d+3.0;}}else for(int i=0;i<3;i++)hit(b,f,atk*.8,0,0);break;
 case 2:if(hi){eff(b,FOG,s,-1,5,atk*.45,Z);eff(b,RATK,s,-1,5,atk*.20,Z);}else{Z.pdur=4;eff(b,THORNS,s,fr,5,atk*.15,Z);}break;
 case 3:if(hi)for(int i=0;i<n;i++)ward(b,s,a[i],hp*.15,6,0);else ward(b,s,fr,hp*.12,5,0);break;
 case 4:if(hi)eff(b,IMBUE,s,-1,10,atk*.55,Z);else{hit(b,f,atk*1.2,0,0);eff(b,RATK,s,-1,8,atk*.15,Z);}break;
 case 5:for(int i=0;i<(hi?4:2);i++)hit(b,f,atk*(hi?.85:.75),0,0);break;
 case 6:if(hi)for(int i=0;i<n;i++)eff(b,REGEN,s,a[i],5,hp*.025,Z);else eff(b,REGEN,s,w,5,hp*.02,Z);break;
 case 7:{int lo=(double)T->hp/T->max<=.40;heal(b,f,T,atk*(hi?(lo?4.0:3.0):(lo?2.4:1.8)),0);break;}
 case 8:Z.cap=hi?.45:.40;if(hi)for(int i=0;i<n;i++)eff(b,VEIL,s,a[i],5,def*1.3,Z);else eff(b,VEIL,s,fr,4,def*.8,Z);break;
 case 9:hit(b,f,atk*(hi?2.0:1.0),0,0);if(hi){eff(b,RATK,s,-1,10,atk*.20,Z);eff(b,SEAL,s,-1,6,atk,Z);}else{eff(b,RDEF,s,-1,7,atk*.12,Z);eff(b,RATK,s,-1,7,atk*.12,Z);}break;
 case 10:if(hi)hit(b,f,atk*4.0,.25,0);else{hit(b,f,atk*2.2,0,0);eff(b,RDEF,s,-1,4,atk*.10,Z);}break;
 case 11:if(hi)ward(b,s,fr,hp*.16,5,atk*1.8+def*2.5);else{hit(b,f,atk+def*1.5,0,0);ward(b,s,fr,hp*.06,4,0);}break;
 case 12:if(hi){ward(b,s,w,atk*2.4,5,0);eff(b,HERB,s,w,5,atk*.25,Z);}else heal(b,f,T,atk*1.4,0);break;
 case 13:if(hi){double k=(double)b->ehp/b->emax<=.30?2.55:1.7;for(int i=0;i<2;i++)hit(b,f,atk*k,0,0);}else hit(b,f,atk*2.3,.2,0);break;
 case 14:Z.counter=atk+def*1.5;Z.ratio=1;eff(b,hi?MIRROR:PARRY,s,fr,hi?5:4,def*(hi?1.5:1.6),Z);break;}
 f->casts++;return 1;}
static int before(B*b,int t,int am){double red=0,refl=0;int who=-1;Eff c[64];int n=b->ne;memcpy(c,b->e,sizeof(Eff)*n);
 for(int i=0;i<n;i++){Eff*e=&c[i];if(e->until<=b->t||e->tgt!=t)continue;
  if(e->kind==VEIL)red+=fmin(am*e->cap,e->value);
  else if(e->kind==MIRROR){refl=fmin(am*.35,e->value);red+=refl;refl*=e->ratio;who=e->src;}
  else if(e->kind==PARRY){red+=fmin(am*.50,e->value);hit(b,&b->f[e->src],e->counter,0,0);for(int j=0;j<b->ne;j++)if(b->e[j].kind==PARRY&&b->e[j].tgt==t){memmove(&b->e[j],&b->e[j+1],sizeof(Eff)*(b->ne-j-1));b->ne--;break;}}
  else if(e->kind==THORNS){Eff Z={0};eff(b,POISON,e->src,-1,e->pdur,e->value,Z);}}
 int bl=(int)floor(am*.60),r=R(red);if(r<bl)bl=r;if(who>=0)hit(b,&b->f[who],fmin((double)bl,refl),0,1);return am-bl>0?am-bl:0;}
static void hurt(F*f,int am){int bl=f->shield<am?f->shield:am;f->shield-=bl;f->hp=f->hp-am+bl;if(f->hp<0)f->hp=0;}
static int alive(B*b){return (b->f[0].hp>0)+(b->f[1].hp>0)+(b->f[2].hp>0);}
static double SMF,SMR,SMW;
static void step(B*b){
 double now=b->t;int L[3],n=0;for(int i=0;i<3;i++)if(b->f[i].hp>0)L[n++]=i;
 for(int i=0;i<n;i++){F*f=&b->f[L[i]];if(now+.00001>=f->ready)if(cast(b,L[i]))f->ready=now+CDS[f->star-1][f->id];if(b->ehp<=0){b->phase=1;return;}}
 b->t=now+.1;
 for(int k=0;k<3;k++){F*f=&b->f[k];sync_(f);Lay c[6];int m=f->nl;memcpy(c,f->L,sizeof(Lay)*m);int w=0;Lay keep[6];
  for(int i=0;i<m;i++){Lay*l=&c[i];if(l->left<=0||l->until<=b->t+.00001||f->hp<=0){if(l->burst>0)hit(b,&b->f[l->src],l->burst,0,0);}else keep[w++]=*l;}
  memcpy(f->L,keep,sizeof(Lay)*w);f->nl=w;reb(f);}
 {Eff c[64];int m=b->ne;memcpy(c,b->e,sizeof(Eff)*m);for(int i=0;i<m;i++){Eff*e=&c[i];
   if((e->kind==POISON||e->kind==FOG||e->kind==REGEN||e->kind==HERB)&&e->next<=b->t+.00001&&e->next<=e->until+.00001){if(e->kind==POISON||e->kind==FOG)hit(b,&b->f[e->src],e->value,0,0);else heal(b,&b->f[e->src],&b->f[e->tgt],e->value,1);e->next+=1.0;}}
  int w=0;for(int i=0;i<m;i++)if(!(c[i].until<=b->t+.00001))b->e[w++]=c[i];b->ne=w;}
 if(b->ehp<=0){b->phase=1;return;}
 b->normal+=.1;b->delay+=fmin(.1,b->stun);b->stun=fmax(0,b->stun-.1);
 if(b->charge&&b->stun>0){b->charge=0;b->breaks++;b->turns=0;}
 if(b->normal>=TICK-.00001){b->normal-=TICK;b->ticks++;double ed=fmax(stat(b,RDEF,b->edef),b->edef*.7);int at=0;for(int i=0;i<3;i++){F*f=&b->f[i];if(f->hp<=0)continue;int d=dmg(f->atk,ed);if(b->t>=f->imbue){double st=0;for(int j=0;j<b->ne;j++)if(b->e[j].kind==IMBUE&&b->e[j].until>b->t)st=fmax(st,b->e[j].value);if(st>0){f->imbue=b->t+1.0;d+=R(st*100.0/(100.0+stat(b,RDEF,b->edef)));}}f->dmg+=d;at+=d;}
  b->ehp-=at;if(b->ehp<0)b->ehp=0;if(!alive(b)){b->phase=2;return;}if(b->ehp<=0){b->phase=1;return;}if(b->ticks>=600){b->phase=2;return;}}
 if(b->t+.00001>=b->ready+b->delay){double ea=stat(b,RATK,b->eatk);int A[3],m=0;for(int i=0;i<3;i++)if(b->f[i].hp>0)A[m++]=i;
  if(b->charge){double sl=1;int w=0;for(int i=0;i<b->ne;i++){if(b->e[i].kind==SEAL&&b->e[i].until>b->t)sl=.70;else b->e[w++]=b->e[i];}b->ne=w;for(int i=0;i<m;i++){int in=R(dmg(ea*b->take*(i?SMR:SMF),b->f[A[i]].def)*sl);if(in<1)in=1;in=before(b,A[i],in);hurt(&b->f[A[i]],in);}b->charge=0;b->smashes++;}
  else if(m){int in=before(b,A[0],dmg(ea*b->take,b->f[A[0]].def));hurt(&b->f[A[0]],in);}
  if(!alive(b))b->phase=2;
  b->ready+=TICK;if(b->rev>=3&&b->boss){b->turns++;b->charge=b->turns%4==3;if(b->charge)b->ready+=TICK*SMW;}
  if(b->phase)return;if(b->ehp<=0){b->phase=1;return;}}
}
static double HPS[60],ATS[60];
static void enc(B*b,int r,int i){int k=RND[r][i];b->idx=i;b->boss=BOSS[k];int at=R(EN[k][1]*ENEMY_ATTACK_SCALE[r]);if(b->rev>=3){b->eatk=R(EN[k][1]*FOE_ATK[r]);b->ehp=b->emax=R(EN[k][0]*FOE_HP[r]);}else{b->eatk=R((double)at*ENEMY_ATTACK_BOOST[r]*CHSC[r/10]);b->ehp=b->emax=R(EN[k][0]*ENEMY_HP_BOOST[r]*CHSC[r/10]);}b->edef=(int)EN[k][2];
 b->t=b->normal=b->delay=b->stun=b->immune=0;b->ready=TICK*(b->rev>=3?1.5:1.0);b->ne=0;b->phase=0;b->ticks=0;b->turns=0;b->charge=0;
 for(int j=0;j<3;j++){F*f=&b->f[j];f->shield=0;int d=f->id;f->ready=(d==2||d==3||d==8||d==14||d==6||d==7||d==12)?0:3;f->nl=0;f->base=f->prev=0;f->hot_used=0;f->hot_sec=-1;f->imbue=0;}}
typedef struct{int win,enc,smash,brk,casts;double sec,hp,left;double dmg[3],aid[3],own[3];}Res;
static void unit_(F*f,int id,int star,int lv,int aw,int iv){memset(f,0,sizeof *f);const int*v=SOL[id][star-1];double bn=1.0*TRAIN[lv]*AWK[aw],rm=ROLE[id]==0?1.10:1.0;f->id=id;f->star=star;{int ro=ROLE[id];double h=R(v[0]*(ro==1?AHP[star-1]:ro==2?SHP[star-1]:1)),a=R(v[1]*(ro==0?TATK[star-1]:1));f->hp=f->max=R(R(h*(1+iv/100.0)*bn)*rm);f->atk=R(a*(1+iv/100.0)*bn);}f->def=R(R(v[2]*(1+iv/100.0)*bn)*rm);}
static Res fight(const int*ids,int star,int lv,int aw,int iv,int r,int rev){B b;memset(&b,0,sizeof b);b.rev=rev;for(int i=0;i<3;i++)unit_(&b.f[i],ids[i],star,lv,aw,iv);int cp=COMP(ids);b.take=1;if(rev>=3){if(cp<4)b.take=FTAKE[cp];if(cp>=7)for(int i=0;i<3;i++)b.f[i].atk=R(b.f[i].atk*FATK[cp==9?2:cp-7]);}Res q;memset(&q,0,sizeof q);double full=b.f[0].max+b.f[1].max+b.f[2].max;q.win=1;
 for(int e=0;e<3;e++){enc(&b,r,e);while(!b.phase&&b.t<600)step(&b);q.sec+=b.t+6.3;if(b.phase!=1){q.win=0;break;}q.enc++;}
 for(int i=0;i<3;i++){q.dmg[i]=b.f[i].dmg;q.aid[i]=b.f[i].heal+b.f[i].ward;q.own[i]=(double)b.f[i].hp/b.f[i].max;q.casts+=b.f[i].casts;}
 q.hp=100.0*(b.f[0].hp+b.f[1].hp+b.f[2].hp)/full;q.left=100.0*b.ehp/b.emax;q.smash=b.smashes;q.brk=b.breaks;return q;}
static void order(int*a,int star){for(int i=0;i<3;i++)for(int j=i+1;j<3;j++){double x=(double)SOL[a[i]][star-1][0]*(100+SOL[a[i]][star-1][2]),y=(double)SOL[a[j]][star-1][0]*(100+SOL[a[j]][star-1][2]);if(y>x){int t=a[i];a[i]=a[j];a[j]=t;}}}
static int COMP(const int*t){int D=0,A=0;for(int i=0;i<3;i++){D+=ROLE[t[i]]==0;A+=ROLE[t[i]]==1;}return D==0?A:D==1?4+A:D==2?7+A:9;}
static void init(void){for(int i=0;i<10;i++)CATK[i]=CTAKE[i]=1;for(int i=0;i<15;i++){for(int j=0;j<3;j++)MOD[i][j]=1;AIDP[i]=1.6;}AIDP[4]=AIDP[9]=3.0;for(int i=0;i<60;i++)HPS[i]=ATS[i]=1;SMF=SM_FRONT;SMR=SM_REST;SMW=SM_WAIT;}
#ifndef LIB
int main(int c,char**v){init();int st=atoi(v[1]),lv=atoi(v[2]),aw=atoi(v[3]),iv=atoi(v[4]),r=atoi(v[5]),rev=c>6?atoi(v[6]):3;
 for(int a=0;a<15;a++)for(int b=a+1;b<15;b++)for(int d=b+1;d<15;d++){int t[3]={a,b,d};order(t,st);Res q=fight(t,st,lv,aw,iv,r-1,rev);printf("%d,%d,%d,%d,%d,%d,%.1f,%.1f,%.1f\n",t[0],t[1],t[2],r,q.win,q.enc,q.sec,q.hp,q.left);}
 return 0;}
#endif
