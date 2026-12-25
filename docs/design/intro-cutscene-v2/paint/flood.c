// 물살 계산: 얕은 물 방정식(2차 정확도, 마른 바닥 처리). 위쪽에서 물이 밀려와 부츠에 부딪히고 벽에 되튀며 차오른다
// gcc -O3 -march=native -ffast-math -o flood flood.c -lm ; ./flood 막는자리.raw 나올자리.raw 화면수 초당화면
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#define NX 180
#define NY 320
#define W (NX+4)
#define HH (NY+4)
#define I(x,y) ((y)*W+(x))
static float U[3][W*HH],V[3][W*HH],K1[3][W*HH],F[W*HH],F2[W*HH],G=105000.f;static unsigned char S[W*HH];
static inline float mm(float a,float b){return a*b<=0?0:(fabsf(a)<fabsf(b)?a:b);}
static inline void vel(float h,float m,float*u){*u=h>1e-3f?m/h:0;}
static inline void hll(float hl,float ul,float tl,float hr,float ur,float tr,float*f){   // 법선 u, 접선 t
  if(hl<1e-4f&&hr<1e-4f){f[0]=f[1]=f[2]=0;return;}
  float cl=sqrtf(G*hl),cr=sqrtf(G*hr),sl,sr;
  if(hl<1e-4f){sl=ur-2*cr;sr=ur+cr;}else if(hr<1e-4f){sl=ul-cl;sr=ul+2*cl;}else{sl=fminf(ul-cl,ur-cr);sr=fmaxf(ul+cl,ur+cr);}
  float f0l=hl*ul,f1l=hl*ul*ul+.5f*G*hl*hl,f0r=hr*ur,f1r=hr*ur*ur+.5f*G*hr*hr;
  if(sl>=0){f[0]=f0l;f[1]=f1l;f[2]=f0l*tl;}else if(sr<=0){f[0]=f0r;f[1]=f1r;f[2]=f0r*tr;}
  else{float d=1/(sr-sl);f[0]=(sr*f0l-sl*f0r+sl*sr*(hr-hl))*d;f[1]=(sr*f1l-sl*f1r+sl*sr*(hr*ur-hl*ul))*d;f[2]=f[0]>0?f[0]*tl:f[0]*tr;}
}
static void edges(float A[3][W*HH],float t){
  for(int y=0;y<HH;y++)for(int k=0;k<2;k++){int a=I(k,y),b=I(3-k,y),c=I(W-1-k,y),d=I(W-4+k,y);A[0][a]=A[0][b];A[1][a]=-A[1][b]*.5f;A[2][a]=A[2][b];A[0][c]=A[0][d];A[1][c]=-A[1][d]*.5f;A[2][c]=A[2][d];}
  for(int x=0;x<W;x++)for(int k=0;k<2;k++){int c=I(x,HH-1-k),d=I(x,HH-4+k);A[0][c]=A[0][d];A[1][c]=A[1][d];A[2][c]=-A[2][d];
    // 위쪽 어귀: 물살이 여러 번 밀려든다
    float q=(x-W*.5f)/W,lag=.10f*(.5f-q)+.03f*sinf(q*19.f),s=t-lag;float hin=0,vin=0;
    if(s>0){float e=fminf(s/.05f,1);hin=e*(.50f+.10f*sinf(q*14.f+s*9.f)+.50f*expf(-s*3.0f)+.30f*expf(-powf((s-.95f)/.13f,2))+.34f*expf(-powf((s-1.75f)/.15f,2))+.30f*expf(-powf((s-2.55f)/.16f,2))+.36f*s);vin=e*(430.f*expf(-s*1.5f)+190.f*expf(-powf((s-.95f)/.14f,2))+210.f*expf(-powf((s-1.75f)/.14f,2))+190.f*expf(-powf((s-2.55f)/.15f,2))+8.f);}
    int a=I(x,k);if(s>0){A[0][a]=hin;A[1][a]=hin*90.f*sinf(q*7.f+s*2.f);A[2][a]=hin*vin;}else{A[0][a]=0;A[1][a]=A[2][a]=0;}}
}
static void rhs(float A[3][W*HH],float R[3][W*HH]){
  memset(R,0,sizeof(K1));
  for(int dir=0;dir<2;dir++){int st=dir?W:1,mn=dir?2:1,mt=dir?1:2;
    for(int y=2-dir;y<HH-2;y++)for(int x=2-(1-dir);x<W-2;x++){int i=I(x,y),j=i+st;if(S[i]&&S[j])continue;
      float h[4],u[4],t[4];int id[4]={i-st,i,j,j+st};
      for(int k=0;k<4;k++){int c=id[k];float hh=A[0][c];h[k]=hh;vel(hh,A[mn][c],&u[k]);vel(hh,A[mt][c],&t[k]);}
      if(S[i]){h[1]=h[2];u[1]=-u[2];t[1]=t[2];h[0]=h[3];u[0]=-u[3];t[0]=t[3];}
      if(S[j]){h[2]=h[1];u[2]=-u[1];t[2]=t[1];h[3]=h[0];u[3]=-u[0];t[3]=t[0];}
      if(S[id[0]]&&!S[i]){h[0]=h[1];u[0]=-u[1];t[0]=t[1];}if(S[id[3]]&&!S[j]){h[3]=h[2];u[3]=-u[2];t[3]=t[2];}
      float hl=h[1],hr=h[2],ul=u[1],ur=u[2],tl=t[1],tr=t[2];
      if(h[0]>.02f&&h[1]>.02f&&h[2]>.02f&&h[3]>.02f){float a=mm(h[1]-h[0],h[2]-h[1])*.5f,b=mm(h[2]-h[1],h[3]-h[2])*.5f;hl+=a;hr-=b;a=mm(u[1]-u[0],u[2]-u[1])*.5f;b=mm(u[2]-u[1],u[3]-u[2])*.5f;ul+=a;ur-=b;a=mm(t[1]-t[0],t[2]-t[1])*.5f;b=mm(t[2]-t[1],t[3]-t[2])*.5f;tl+=a;tr-=b;}
      float f[3];hll(hl,ul,tl,hr,ur,tr,f);
      if(!S[i]){R[0][i]-=f[0];R[mn][i]-=f[1];R[mt][i]-=f[2];}if(!S[j]){R[0][j]+=f[0];R[mn][j]+=f[1];R[mt][j]+=f[2];}}}
}
int main(int c,char**v){
  static unsigned char m[NX*NY];FILE*f=fopen(v[1],"rb");if(fread(m,1,NX*NY,f)!=NX*NY)return 1;fclose(f);for(int y=0;y<NY;y++)for(int x=0;x<NX;x++)S[I(x+2,y+2)]=m[y*NX+x];
  int N=atoi(v[3]);float fps=atof(v[4]),t=0;FILE*o=fopen(v[2],"wb");srand(5);
  float sx[14],sy[14],st[14];for(int k=0;k<14;k++){sx[k]=12+rand()%(NX-20);sy[k]=20+rand()%(NY-40);st[k]=.35f+(rand()%240)/100.f;}
  for(int n=0;n<N;n++){float te=n/fps;
    while(t<te-1e-6f){float mx=1;for(int i=0;i<W*HH;i++)if(!S[i]&&U[0][i]>1e-3f){float a=hypotf(U[1][i],U[2][i])/U[0][i]+sqrtf(G*U[0][i]);if(a>mx)mx=a;}
      float dt=fminf(.38f/mx,te-t);dt=fminf(dt,.002f);
      edges(U,t);rhs(U,K1);for(int k=0;k<3;k++)for(int i=0;i<W*HH;i++)V[k][i]=U[k][i]+dt*K1[k][i];
      edges(V,t+dt);rhs(V,K1);for(int k=0;k<3;k++)for(int i=0;i<W*HH;i++)U[k][i]=.5f*(U[k][i]+V[k][i]+dt*K1[k][i]);
      for(int i=0;i<W*HH;i++){if(S[i]||U[0][i]<0)U[0][i]=0;float h=U[0][i];if(h<1e-3f){U[1][i]=U[2][i]=0;continue;}float a=hypotf(U[1][i],U[2][i])/h,g=1/(1+dt*(.0022f*a/fmaxf(h,.06f)+.10f));if(a>1300)g*=1300/a;U[1][i]*=g;U[2][i]*=g;}
      // 바닥에서 솟는 물(물결을 계속 일으킨다)
      for(int k=0;k<14;k++){float s=t-st[k];if(s>0&&s<.5f)for(int y=-4;y<=4;y++)for(int x=-4;x<=4;x++){int X=sx[k]+x+2,Y=sy[k]+y+2;if(X<2||Y<2||X>=NX+2||Y>=NY+2)continue;float r=x*x+y*y;if(!S[I(X,Y)])U[0][I(X,Y)]+=dt*9.f*sinf(s*12.6f)*expf(-r*.18f)*(U[0][I(X,Y)]>.3f);}}
      // 거품: 물살이 부딪혀 모이는 곳에서 생겨 흐르다 사라진다
      for(int y=2;y<HH-2;y++)for(int x=2;x<W-2;x++){int i=I(x,y);if(S[i]){F2[i]=0;continue;}float h=U[0][i],u,w;vel(h,U[1][i],&u);vel(h,U[2][i],&w);float X=x-u*dt,Y=y-w*dt;if(X<2)X=2;if(Y<2)Y=2;if(X>W-3.01f)X=W-3.01f;if(Y>HH-3.01f)Y=HH-3.01f;int a=X,b=Y;float p=X-a,q=Y-b;
        float s=(F[I(a,b)]*(1-p)+F[I(a+1,b)]*p)*(1-q)+(F[I(a,b+1)]*(1-p)+F[I(a+1,b+1)]*p)*q,ue,uw,vn,vs;int e=I(x+1,y),ww=I(x-1,y),no=I(x,y-1),so=I(x,y+1);vel(U[0][e],U[1][e],&ue);vel(U[0][ww],U[1][ww],&uw);vel(U[0][no],U[2][no],&vn);vel(U[0][so],U[2][so],&vs);
        float dv=(ue-uw+vs-vn)*.5f,sl=hypotf(U[0][e]-U[0][ww],U[0][so]-U[0][no])*.5f;float g=0;if(h>.03f)g=fmaxf(0,-dv-22.f)*.05f+fmaxf(0,sl-.05f)*30.f;s+=dt*g;s*=1-dt*(1.1f+1.0f*fminf(h,1.5f));F2[i]=fminf(s,1.3f);}
      memcpy(F,F2,sizeof F);t+=dt;}
    // 저장: 높이, 거품, 속도
    static float b[NX*NY];for(int k=0;k<4;k++){for(int y=0;y<NY;y++)for(int x=0;x<NX;x++){int i=I(x+2,y+2);float q=0;if(k<1)q=U[0][i];else if(k==1)q=F[i];else vel(U[0][i],U[k-1][i],&q);b[y*NX+x]=q;}fwrite(b,4,NX*NY,o);}
  }
  fclose(o);return 0;}
