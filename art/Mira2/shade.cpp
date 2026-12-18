#include <cmath>
#include <algorithm>
#include <cstdio>
using namespace std;
struct Vec {float x,y,z;
 Vec operator+(Vec q)const{return{x+q.x,y+q.y,z+q.z};}
 Vec operator*(double k)const{return{float(x*k),float(y*k),float(z*k)};}
};
struct V{float u,v;Vec p;};
struct RGBA{Vec c;float a;};
const int N=2048;
RGBA ref[1774][887],tex[N][N];
float sat(float v){return clamp(v,0.f,1.f);}
Vec mix(Vec a,Vec b,float k){return a*(1-sat(k))+b*sat(k);}
Vec sr(double r,double g,double b){return {float(pow(r/255,1.0)),float(pow(g/255,1.0)),float(pow(b/255,1.0))};}
Vec img(float x,float y){
 x=clamp(x,1.f,885.f);y=clamp(y,1.f,1772.f);int i=x,j=y;
 return mix(mix(ref[j][i].c,ref[j][i+1].c,x-i),mix(ref[j+1][i].c,ref[j+1][i+1].c,x-i),y-j);
}
float lut(double t,initializer_list<pair<double,double>> table){
 auto p=*table.begin();for(auto q:table){if(t<=q.first)return p.first==q.first?p.second:p.second+(q.second-p.second)*(t-p.first)/(q.first-p.first);p=q;}return p.second;
}
int region(Vec v,RGBA &out){
 double t=500-500*v.z,x=v.x*500+1,a=abs(x),d=-500*v.y;
 double n=sin(435*x+41*t+182*d)*sin(11*t+224*x);
 Vec skin=sr(235,184,158)*(1+.024*n);
 double tint=exp(-pow((t-620)/25,2))+.7*exp(-pow((t-328)/14,2))+.55*exp(-pow((t-473)/29,2));
 skin=mix(skin,sr(210,119,99),tint*.38);
 Vec black=sr(32,27,32),silver=sr(200,192,185),white=sr(234,227,224);
 int id=0;Vec c=skin;
 bool arm=t>171&&t<532&&a>lut(t,{{171,61},{205,63},{244,65},{298,70},{355,79},{445,105},{525,114}});
 if(t>151&&t<280&&d< -43&&a<71)arm=false;
 if(t>173&&t<205&&d>=-43&&a>43+0.37*(t-161)&&d<2)arm=true;
 if(arm){
 if((x<0&&abs(t-430-.33*(a-137))<4)||(x>0&&abs(t-430+.25*(a-137))<1.6)){id=5;c=x<0?black:silver;}
 if(x>0&&d>0&&abs(t-406)<13&&abs(a-130-.25*(t-406))<5)c=mix(c,black,.7+.27*sin(a*2+t*.8));
 }else if(t<340&&((t<173&& (d< -24||a>lut(t,{{24,0},{53,0},{70,9},{99,19},{120,24},{142,19},{170,23}})))||(d< -43&&a<67&&t<280)||(d<-34&&t>=280&&t<334&&a<58)||(x>24&&x<61&&t>=165&&t<284&&d>0&&abs(x-36-.13*(t-168))<18-(max(t-241.,0.)*.29)))){
 id=1;double q=(t<80?atan2(x,88-t)*46:x)+2*sin(t*.06+x*.022)+sin(t*.12);
 if(abs(x)>43)q+=d*.45;
 c=sr(23,20,25)*(1+.24*sin(q*2.7)+.21*sin(q*1.1)+.14*sin(q*6.8)+.22*sin(q*.55)+.05*n);
 }else if(t<168){
 if(abs(t-156)<3.1){id=5;c=black;}
 }else if(t<358-.19*a){
 double edge=lut(t,{{168,33},{210,31},{245,18},{298,0}});
 if((d<0&&t>192)||(t>171&&a>edge&&a<lut(t,{{171,42},{204,53},{222,64},{252,72},{355,80}}))||t>298){
 id=2;c=black*(1+.08*n+.13*sin(.37*x+.06*t)+.06*sin(3*t));
 if(abs(a-edge)<1.4)c=c*1.75;
 }
 }else if(t<373-.19*a){id=5;c=black;}
 else if(t<471-.26*a+sin(.33*x)-.23*d){
 id=3;
 double hem=471-.26*a-.23*d-t;
 c=sr(164,188,211)*(1+.095*n+.05*sin(3*x+t)+.11*sin(t*.12+x*.038));
 if(hem<5)c=white;
 if(d< -35&&abs(a-39)<22&&t>390-.13*a&&t<435-abs(a-39)*.42){
 c=c*.86;if(min({22-abs(a-39),t-390+.13*a,435-abs(a-39)*.42-t})<1.4)c=sr(224,215,196);}
 }else if(t>830){id=4;c=white*(.93+.055*cos(2.4*x)+.035*n);
 if(t>892)c=sr(219,213,208)*(1+.05*n);
 if(abs(t-951)<1.6||abs(t-963)<1.2||abs(t-835)<1)c=c*.66;
 if(t>965)c=c*.74;
 }
 if(t>446&&t<506&&a<100&&((d>29&&t<484)||(d>16&&a>81)||(d< -50&&t>473-.26*a)||(d>21&&a<29&&t<482))){c=white;id=3;}
 if(t>465&&t<510&&a<14&&d>14){id=3;c=white;}
 if(!arm&&d>35&&t>341&&t<540&&(abs(x-10)<11||hypot(x,(t-357)*1.25)<19)){id=5;c=black;}
 // Camera UV for the sculpt's frontal landmarks
 double u=443+x*lut(t,{{24,1.81},{70,1.83},{99,1.92},{125,1.85},{162,1.75},{294,1.73},{358,1.81},{445,1.85},{541,1.78},{975,1.79}});
 double v0=lut(t,{{24,29},{56,83},{99,152},{110,185},{120,204},{137,229},{156,255},{174,290},{231,370},{298,532},{357,634},{440,771},{466,819},{535,945},{830,1452},{895,1550},{975,1718}});
 if(t<61&&a<13&&d>24){id=1;c=sr(26,22,25);}
 if(!arm&&t<143&&d>12){
 if(t>60&&t<80&&a<6)c=skin;
 double k=sat((d-12)/11)*sat((39-a)/9)*sat((t-58)/6);
 c=mix(c,img(u,v0),k);
 }else if(!arm&&t<540&&d>0){
 double k=sat((d-3)/16)*sat((lut(t,{{143,16},{168,20},{182,38},{210,49},{240,62},{311,43},{345,51},{390,64},{440,78},{470,71},{490,30},{540,17}})-a)/7);
 if(x>32&&t>173&&t<224&&a<56&&d>0){c=sr(25,21,24);id=1;}
 if(t>459)k*=max(sat((d-39)/5),sat((466-t)/7));
 c=mix(c,img(u,v0),k);
 }
 // Rebuild skin tones around the modeled sockets and brow bones
 if(t>66 && t<127 && d>20){
  float w=sat((26-a)/4)*sat((t-66-a*.63)/6)*sat((121-t)/12)*sat((d-22)/7);
  float blush=exp(-pow((t-107)/6,2)-pow((a-17)/8,2));
  float socket=exp(-pow((t-96)/4.3,2)-pow((a-14)/9,2));
  Vec tone=mix(sr(249,202,177),sr(214,117,107),blush*.52);
  tone=mix(tone,sr(141,72,61),socket*.62);
  tone=mix(tone,sr(211,137,111),sat((a-16)/8)*.58);
  c=mix(c,tone,w*max(sat((a-2)/4),sat((101-t)/6)));
  if(w>.5)id=0;
 }
 if(t>=171 && t<223 && a<64 && d>0 && x<0){
  double E=34-.112*(t-171);
  if(a>E-4 && a<56)c=mix(c,mix(skin,black,sat(min(a-E,E+10+.21*(t-171)-a)+.6)),sat((t-171)/4)*sat((216-t)/8));
 }
 if(!arm&&t>209&&t<306&&a<46&&d>21){
  double E=lut(t,{{209,31},{236,24},{267,13.2},{298,0},{306,0}});
  double q=a-E;
  if(t>298)q+=t-298;
  Vec fabric=black*(1+.085*n+.12*sin(x*.57+t*.12)+.19*exp(-pow((q-2)/.88,2)));
  float mask=sat((t-209)/13)*sat((306-t)/7)*sat((46-a)/8)*sat((q+6)/4);
  c=mix(c,mix(skin,fabric,sat(q+.55)),mask);
  if(q>0)id=2;
 }
 if(t>350 && t<539 && x>1 && x<23 && d>39 && t>376){c=sr(28,24,28)*(1+.09*n);id=5;}
 if(t>451 && t<512 && a<10 && d<40 && d>8){c=white;id=3;}
 if(t>376&&t<453&&id==3)c=c*(1+.058*sin((x*2.7+t*2.2)+d)+.08*n);
 if(t>213&&t<322&&d< -43&&a<70){id=1;}
 if(!arm&&t>171&&t<310&&a<68&&d>0){
  double E=lut(t,{{173,34},{209,31},{236,24},{267,13.2},{298,0}});
  double W=lut(t,{{171,43},{195,48},{208,58},{219,67}});
  double q=min(a-E+max(0.,t-298),W-a);
  Vec satin=black*(1+.09*n+.10*sin(.51*x+.095*t)+.06*sin(.55*t-.08*x));
  if(id!=1 && !(x>20&&t<224)){if(q> -2.05){c=mix(c,satin,min(sat((t-171)/5),sat((310-t)/17)));id=2;}else if(q> -9){c=mix(skin,c,sat((-q-4)/5));id=0;}}
 }
 if(d< -42&&a<69&&t>150&&t<231){c=sr(23,20,25)*(1+.18*sin(2*x+t*.09));id=1;}
 if(t>370&&t<391&&d>39&&x<4&&a<16){id=3;c=sr(165,188,211);}
 out={c,1};return id;
}
int main(){
 fread(ref,1,sizeof ref,fopen("ref.bin","rb"));auto f=fopen("uv.bin","rb"),l=fopen("groups","wb");V p[3];
 while(fread(p,sizeof(V),3,f)==3){
 RGBA r;fputc(region((p[0].p+p[1].p+p[2].p)*(1./3),r),l);
 for(auto &q:p){q.u=q.u*N-.5;q.v=q.v*N-.5;}
 auto [a,b,c]=p;double D=(b.v-c.v)*(a.u-c.u)+(c.u-b.u)*(a.v-c.v);
 for(int u=0;u<=4;u++)for(int v=0;v<=4-u;v++){float i=u*.25,j=v*.25,k=1-i-j;int x=clamp(int(a.u*i+b.u*j+c.u*k+.5),0,N-1),y=clamp(int(a.v*i+b.v*j+c.v*k+.5),0,N-1);if(!tex[y][x].a)region(a.p*i+b.p*j+c.p*k,tex[y][x]);}
 if(abs(D)<1e-8)continue;
 for(int y=max(0,int(min({a.v,b.v,c.v})));y<=min(float(N-1),max({a.v,b.v,c.v}));y++)
 for(int x=max(0,int(min({a.u,b.u,c.u})));x<=min(float(N-1),max({a.u,b.u,c.u}));x++){
 double i=((b.v-c.v)*(x-c.u)+(c.u-b.u)*(y-c.v))/D,j=((c.v-a.v)*(x-c.u)+(a.u-c.u)*(y-c.v))/D;
 if(i>=0&&j>=0&&i+j<=1)region(a.p*i+b.p*j+c.p*(1-i-j),tex[y][x]);
 }}
 for(int k=1;k<9;k++)for(int y=1;y<N-1;y++)for(int x=1;x<N-1;x++)if(!tex[y][x].a){
 for(auto q:{tex[y-1][x],tex[y+1][x],tex[y][x-1],tex[y][x+1]})if(q.a&&q.a<=k){tex[y][x]={q.c,float(k+1)};break;}}
 for(auto &row:tex)for(auto &q:row)q.a=1;
 fwrite(tex,1,sizeof tex,fopen("atlas.bin","wb"));
}
