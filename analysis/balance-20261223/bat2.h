#include <math.h>
#include <string.h>
#include "data.h"
static inline int R0(double x){return (int)(x<0?-floor(-x+.5):floor(x+.5));}
static const int CDS[3][15]={{7,8,8,9,9,6,8,9,8,8,9,8,9,8,8},{6,8,8,8,8,5,7,8,8,7,8,7,7,7,6},{8,10,9,11,10,7,10,10,10,9,10,9,9,8,10}};
static const double TR[4]={.7,.8,.9,1.},AW[4]={1.,1.25,1.5,2.},RB[3]={1,1.04,1.08};
static double KA=1,KH=1,KP=1,KD=1;static int FIX=0;static double PM=1;
typedef struct{int id,star,lv,aw,rar,iv[3];}U;
typedef struct{int key,src;double left,until,burst;}L;
typedef struct{int id,star,hp,mx,atk,def,sh,shp;double base,ready,hotu,imb;int hots,nl;L l[8];}F;
enum{POISON=1,FOG,REGEN,HERB,THORNS,RATK,RDEF,IMBUE,SEAL,VEIL,MIRROR,PARRY};
typedef struct{int k,src,tgt;double until,next,val,cap,ctr,refl,pdur;}E;
typedef struct{F f[3];E e[64];int ne;int ehp,emx,eatk,edef,idx,ticks,over;double t,nt,eready,edelay,stun,imm;double support,patk,pboss;}B;
static double estat(B*b,int k,int raw){for(int i=0;i<b->ne;i++)if(b->e[i].k==k&&b->e[i].until>b->t&&b->e[i].val>0)return raw-raw*.40;return raw;}
static void addE(B*b,int k,int s,int tg,double dur,double v,E x){int n=0;for(int i=0;i<b->ne;i++){E*q=&b->e[i];if(!(q->k==k&&q->tgt==tg&&((k!=RATK&&k!=RDEF)||q->src==s)))b->e[n++]=*q;}
 b->ne=n;x.k=k;x.src=s;x.tgt=tg;x.until=b->t+dur;x.next=b->t+1.0;x.val=v;b->e[b->ne++]=x;}
static const E E0={0};
static void syncS(F*f){double lost=fmax(0,(double)f->shp-f->sh),bs=fmin(f->base,lost);f->base-=bs;lost-=bs;for(int i=0;i<f->nl;i++){double k=fmin(f->l[i].left,lost);f->l[i].left-=k;lost-=k;}if(f->sh>f->shp)f->base+=f->sh-f->shp;f->shp=f->sh;}
static void reb(F*f){double t=f->base;for(int i=0;i<f->nl;i++)t+=f->l[i].left;int a=R0(f->mx*.35),c=R0(t);f->sh=a<c?a:c;f->shp=f->sh;}
static void shield(B*b,int s,F*t,double am,double dur,double burst){F*f=&b->f[s];syncS(t);int key=f->id*10+f->star,n=0;for(int i=0;i<t->nl;i++)if(t->l[i].key!=key)t->l[n++]=t->l[i];t->nl=n;reb(t);double ad=fmax(0,fmin(am,t->mx*.35-t->sh));t->l[t->nl++]=(L){key,s,ad,b->t+dur,burst};reb(t);}
static void heal(B*b,F*t,double am,int hot){if(t->hp<=0)return;double lim=t->mx*.30;if(hot){int s=(int)floor(b->t+.0001);if(t->hots!=s){t->hots=s;t->hotu=0;}lim=fmax(0,t->mx*.05-t->hotu);}int a=(int)floor(fmin(am,lim));if(a<0)a=0;int m=t->mx-t->hp;if(a>m)a=m;t->hp+=a;if(hot)t->hotu+=a;}
static void hit(B*b,double p,double ign,int raw){double d=raw?0:estat(b,RDEF,b->edef)*(1-ign);int a=R0(p*100./(100.+fmax(0,d)));if(a<1)a=1;if(b->pboss>0&&b->idx==2){a=R0(a*(1+b->pboss));if(a<1)a=1;}if(a>b->ehp)a=b->ehp;b->ehp-=a;}
static int dmg(double atk,double d){int a=R0(atk*.2*100./(100.+fmax(0,d)));return a<1?1:a;}
static int cast(B*b,int s){F*f=&b->f[s];int al[3],n=0;for(int i=0;i<3;i++)if(b->f[i].hp>0)al[n++]=i;if(!n||b->ehp<=0)return 0;int fr=al[0],w=al[0];for(int i=1;i<n;i++)if((double)b->f[al[i]].hp/b->f[al[i]].mx<(double)b->f[w].hp/b->f[w].mx)w=al[i];
 F*T=&b->f[w],*Fr=&b->f[fr];int id=f->id,hi=f->star==3;double pw=1;if(id==4||id==6||id==7||id==9||id==12)pw=b->support*(id==4?3.:id==9?5.:1.)*KP;double raw=(FIX&&(id==9||id==4))?f->atk:0;
 double atk=f->atk*pw,hp=f->mx*pw,def=f->def;E x=E0;x.pdur=4;x.refl=1;
 if(f->star==1){if((id==6||id==7)&&T->hp==T->mx)return 0;if(id==8&&Fr->hp==Fr->mx)return 0;
  switch(id){case 0:hit(b,atk,0,0);heal(b,f,hp*.03,0);break;case 1:hit(b,atk*1.5,0,0);break;case 2:x.pdur=3;addE(b,THORNS,s,fr,4,atk*.08,x);break;case 3:shield(b,s,Fr,hp*.08,4,0);break;case 4:addE(b,IMBUE,s,-1,3,(FIX==2?raw*PM:FIX==3?raw*1.6:atk)*.2,x);break;case 5:hit(b,atk*.6,0,0);hit(b,atk*.6,0,0);break;case 6:addE(b,REGEN,s,w,4,hp*.015,x);break;case 7:heal(b,T,atk*1.2,0);break;case 8:heal(b,Fr,hp*.08,0);break;case 9:hit(b,(raw>0?raw*PM:atk)*.8,0,0);addE(b,RATK,s,-1,4,atk*.08,x);break;case 10:hit(b,atk*1.5,.25,0);break;case 11:x.ctr=atk*.6+def;addE(b,PARRY,s,fr,4,def*1.5,x);break;case 12:shield(b,s,Fr,atk*1.2,4,0);break;case 13:addE(b,POISON,s,-1,4,atk*.15,x);break;case 14:x.refl=.5;addE(b,MIRROR,s,fr,3,def*.8,x);break;}return 1;}
 if((id==6||id==7||id==12)&&T->hp==T->mx)return 0;
 switch(id){
 case 0:if(hi)hit(b,atk*3.4,.5,0);else for(int i=0;i<2;i++)hit(b,atk*.9,0,0);break;
 case 1:if(hi){hit(b,atk*4.2,0,0);if(b->t>=b->imm){double d=b->idx==2?.5:1.;b->stun=d;b->imm=b->t+d+3.;}}else for(int i=0;i<3;i++)hit(b,atk*.8,0,0);break;
 case 2:if(hi){addE(b,FOG,s,-1,5,atk*.45,x);addE(b,RATK,s,-1,5,atk*.2,x);}else addE(b,THORNS,s,fr,5,atk*.15,x);break;
 case 3:if(hi)for(int i=0;i<n;i++)shield(b,s,&b->f[al[i]],hp*.15,6,0);else shield(b,s,Fr,hp*.12,5,0);break;
 case 4:if(hi)addE(b,IMBUE,s,-1,10,(FIX==2?raw*PM:FIX==3?raw*1.6:atk)*.55,x);else{hit(b,(raw>0?raw*PM:atk)*1.2,0,0);addE(b,RATK,s,-1,8,atk*.15,x);}break;
 case 5:for(int i=0;i<(hi?4:2);i++)hit(b,atk*(hi?.85:.75),0,0);break;
 case 6:if(hi)for(int i=0;i<n;i++)addE(b,REGEN,s,al[i],5,hp*.025,x);else addE(b,REGEN,s,w,5,hp*.02,x);break;
 case 7:{int low=(double)T->hp/T->mx<=.40;heal(b,T,atk*(hi?(low?4.:3.):(low?2.4:1.8)),0);}break;
 case 8:x.cap=hi?.35:.25;if(hi)for(int i=0;i<n;i++)addE(b,VEIL,s,al[i],5,def*1.3,x);else addE(b,VEIL,s,fr,4,def*.8,x);break;
 case 9:hit(b,(raw>0?raw*PM:atk)*(hi?2.:1.),0,0);if(hi){addE(b,RATK,s,-1,10,atk*.2,x);addE(b,SEAL,s,-1,6,atk,x);}else{addE(b,RDEF,s,-1,7,atk*.12,x);addE(b,RATK,s,-1,7,atk*.12,x);}break;
 case 10:if(hi)hit(b,atk*4.,0,0);else{hit(b,atk*2.2,0,0);addE(b,RDEF,s,-1,4,atk*.1,x);}break;
 case 11:if(hi)shield(b,s,Fr,hp*.16,5,atk*1.8+def*2.5);else{hit(b,atk+def*1.5,0,0);shield(b,s,Fr,hp*.06,4,0);}break;
 case 12:if(hi){shield(b,s,T,atk*2.4,5,0);addE(b,HERB,s,w,5,atk*.25,x);}else heal(b,T,atk*1.4,0);break;
 case 13:if(hi){double k=(double)b->ehp/b->emx<=.30?2.55:1.7;hit(b,atk*k,0,0);hit(b,atk*k,0,0);}else hit(b,atk*2.3,.2,0);break;
 case 14:x.ctr=atk+def*1.5;addE(b,hi?MIRROR:PARRY,s,fr,hi?5:4,def*(hi?1.5:2.5),x);break;}
 return 1;}
static void eattack(B*b){int fr=-1;for(int i=0;i<3&&fr<0;i++)if(b->f[i].hp>0)fr=i;if(fr<0)return;F*t=&b->f[fr];int am=dmg(estat(b,RATK,b->eatk),t->def);double red=0,refl=0;int rs=-1;E c[64];int n=b->ne;memcpy(c,b->e,n*sizeof(E));
 for(int i=0;i<n;i++){E*e=&c[i];if(e->until<=b->t||e->tgt!=fr)continue;F*f=&b->f[e->src];
  if(e->k==VEIL)red+=fmin(am*e->cap,e->val);else if(e->k==MIRROR){refl=fmin(am*.35,e->val);red+=refl;refl*=e->refl;rs=e->src;}
  else if(e->k==PARRY){(void)f;red+=fmin(am*.5,e->val);hit(b,e->ctr,0,0);for(int j=0;j<b->ne;j++)if(b->e[j].k==PARRY&&b->e[j].tgt==fr){memmove(&b->e[j],&b->e[j+1],(b->ne-j-1)*sizeof(E));b->ne--;break;}}
  else if(e->k==THORNS)addE(b,POISON,e->src,-1,e->pdur,e->val,E0);}
 int bl=(int)floor(am*.60),r=R0(red);if(r<bl)bl=r;if(rs>=0)hit(b,fmin(bl,refl),0,1);am-=bl;if(am<0)am=0;
 int k=t->sh<am?t->sh:am;t->sh-=k;t->hp-=am-k;if(t->hp<0)t->hp=0;}
/* returns 1 win 0 loss; *T = seconds incl. transitions */
static int battle(const U*u,int round,double patk,double pboss,double*TT){B b;memset(&b,0,sizeof b);b.support=1.6;b.pboss=pboss;
 for(int i=0;i<3;i++){F*f=&b.f[i];const int*s=ST[u[i].id][u[i].star-1];double bn=(u[i].star==3?RB[u[i].rar]:1.)*TR[u[i].lv]*AW[u[i].aw];int h=R0(s[0]*(1+u[i].iv[0]/100.)*bn),a=R0(s[1]*(1+u[i].iv[1]/100.)*bn),d=R0(s[2]*(1+u[i].iv[2]/100.)*bn);double rm=ROLE[u[i].id]==1?1.10:1.;f->id=u[i].id;f->star=u[i].star;if(ROLE[f->id]==0){a=R0(a*KA);h=R0(h*KH);d=R0(d*KD);}f->hp=f->mx=R0(h*rm);f->atk=R0((double)a*(1+patk));f->def=R0(d*rm);}
 double tot=0;int r=round-1;
 for(b.idx=0;b.idx<3;b.idx++){const int*e=EN[r][b.idx];b.eatk=R0(R0(e[1]*SA[r])*BA[r]*CS[r/10]);b.ehp=b.emx=R0(e[0]*BH[r]*CS[r/10]);b.edef=e[2];b.ticks=0;b.t=b.nt=0;b.eready=1.5;b.edelay=0;b.ne=0;b.stun=b.imm=0;
  for(int i=0;i<3;i++){F*f=&b.f[i];f->sh=f->shp=0;f->base=0;f->nl=0;f->ready=(f->id==2||f->id==3||f->id==8||f->id==14||f->id==6||f->id==7||f->id==12)?0:3;f->hotu=0;f->hots=-1;f->imb=0;}
  tot+=4;int res=0;
  while(!res){double now=b.t;int al[3];for(int i=0;i<3;i++)al[i]=b.f[i].hp>0;
   for(int i=0;i<3&&!res;i++)if(al[i]){if(now+.00001>=b.f[i].ready&&cast(&b,i))b.f[i].ready=now+CDS[b.f[i].star-1][b.f[i].id];if(b.ehp<=0)res=1;}
   if(res)break;b.t=now+.1;
   for(int i=0;i<3;i++){F*f=&b.f[i];syncS(f);for(int j=0;j<f->nl;){L l=f->l[j];if(l.left<=0||l.until<=b.t+.00001||f->hp<=0){if(l.burst>0)hit(&b,l.burst,0,0);memmove(&f->l[j],&f->l[j+1],(f->nl-j-1)*sizeof(L));f->nl--;}else j++;}reb(f);}
   for(int j=0;j<b.ne;){E*e=&b.e[j];if((e->k>=POISON&&e->k<=HERB)&&e->next<=b.t+.00001&&e->next<=e->until+.00001){if(e->k<=FOG)hit(&b,e->val,0,0);else heal(&b,&b.f[e->tgt],e->val,1);e->next+=1.;}if(e->until<=b.t+.00001){memmove(e,e+1,(b.ne-j-1)*sizeof(E));b.ne--;}else j++;}
   if(b.ehp<=0){res=1;break;}
   b.nt+=.1;b.edelay+=fmin(.1,b.stun);b.stun=fmax(0,b.stun-.1);
   if(b.nt>=1.5-.00001){b.nt-=1.5;b.ticks++;double ed=fmax(estat(&b,RDEF,b.edef),b.edef*.7),es=estat(&b,RDEF,b.edef);int at=0;
    for(int i=0;i<3;i++){F*f=&b.f[i];if(f->hp<=0)continue;int d=dmg(f->atk,ed);if(!(b.t<f->imb)){double s=0;for(int j=0;j<b.ne;j++)if(b.e[j].k==IMBUE&&b.e[j].until>b.t)s=fmax(s,b.e[j].val);if(s>0)f->imb=b.t+1.;d+=R0(s*100./(100.+es));}if(pboss>0&&b.idx==2)d=R0(d*(1+pboss));at+=d;}
    b.ehp-=at;if(b.ehp<0)b.ehp=0;if(b.ehp<=0){res=1;break;}if(b.ticks>=600){res=2;break;}}
   if(b.t+.00001>=b.eready+b.edelay){eattack(&b);b.eready+=1.5;if(!(b.f[0].hp>0||b.f[1].hp>0||b.f[2].hp>0)){res=2;break;}if(b.ehp<=0){res=1;break;}}}
  tot+=b.t;if(res==2){*TT=tot+1;return 0;}tot+=2.3;}
 *TT=tot;return 1;}
