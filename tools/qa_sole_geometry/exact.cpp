#include <vector>
#include <cmath>
#include <algorithm>
using std::min;using std::max;
struct Tri{double x,y,z,x1,z1,x2,z2,inv,h1,h2;};
static std::vector<Tri> bins[200][160];
static int gridx(float x){return min(199,max(0,(int)std::floor((x+5)*20)));} static int gridz(float z){return min(159,max(0,(int)std::floor((z+4)*20)));}
extern "C" void init(int N,const float*p){
 for(int i=0;i<N;i++,p+=9){
  double x=p[0], z=p[2], x1=p[3]-x,z1=p[5]-z,x2=p[6]-x,z2=p[8]-z,det=x1*z2-x2*z1;
  if(det>=-1e-11) continue; // upward normals, nondegenerate.
  Tri t={x,p[1],z,x1,z1,x2,z2,1/det,p[4]-p[1],p[7]-p[1]};
  for(int xx=gridx(std::min({p[0],p[3],p[6]}));xx<=gridx(std::max({p[0],p[3],p[6]}));xx++)for(int zz=gridz(std::min({p[2],p[5],p[8]}));zz<=gridz(std::max({p[2],p[5],p[8]}));zz++)bins[xx][zz].push_back(t);
 }
}
static double floor_y(double x,double z){double h=0;
 for(auto &t:bins[gridx(x)][gridz(z)]){double X=x-t.x,Z=z-t.z;double u=(X*t.z2-Z*t.x2)*t.inv, v=(t.x1*Z-t.z1*X)*t.inv;
  if(u>=-1e-7&&v>=-1e-7&&u+v<=1.0000001)h=max(h,t.y+t.h1*u+t.h2*v);
 }return h;}
extern "C" void audit(int n,int frames,const float* xyz,const int* joints,const float* weights,const float* matrices, double*out){
 double all=1e8;long long bad=0;int fi=0,vi=0;double fx=0,fy=0,fz=0;
 for(int f=0;f<frames;f++,matrices+=96)for(int v=0;v<n;v++){
   auto p=xyz+3*v; double X=0,Y=0,Z=0;for(int k=0;k<4;k++){auto j=joints[v*4+k];auto w=weights[v*4+k];if(!w||j<0)continue;auto t=matrices+12*j;
   X+=w*(t[0]*p[0]+t[1]*p[1]+t[2]*p[2]+t[3]);Y+=w*(t[4]*p[0]+t[5]*p[1]+t[6]*p[2]+t[7]); Z+=w*(t[8]*p[0]+t[9]*p[1]+t[10]*p[2]+t[11]);}
   double d=Y-floor_y(X,Z); if(d<all){all=d;fi=f;vi=v;fx=X;fy=Y;fz=Z;}if(d<-.0001)bad++;
 }
 out[0]=all;out[1]=fi;out[2]=vi;out[3]=bad;out[4]=fx;out[5]=fy;out[6]=fz;
}
