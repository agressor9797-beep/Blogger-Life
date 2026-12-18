#include <cmath>
#include <cstdio>
#include <algorithm>
#include <random>
using namespace std;
double sq(double x){return x*x;}
double g(double x){return exp(-x*x);}
int main(){
 mt19937 gen(37);normal_distribution<double>rnd;
 for(int k=0;k<2;k++){
 auto f=fopen(k?"silk.bin":"denim.bin","wb");
 for(int y=0;y<1024;y++)for(int x=0;x<1024;x++){
 float rgba[4]={0,0,0,1};double u=x/1024.,v=y/1024.,a=6.28318530718*u;
 if(k){
 double p=a+.016*sin(14*v+3*a)+.006*sin(23*v+a)+.02*sin(7*v-4*a);
 double h=.92+.19*cos(11*p)+.14*sin(23*p)+.17*cos(48*p)+.16*sin(94*p)+.18*sin(132*p)+.1*cos(198*p)+.04*rnd(gen);
 h*=.95+.37*g((v-.22-.056*sin(a*3))/.065)+.2*g((v-.7-.042*cos(a*4))/.11);
 h*=1-.36*pow(cos(a*5),8);
 rgba[0]=33*h;rgba[1]=29*h;rgba[2]=34*h;
 }else{
 double z=v+.012*sin(6*a+v*9)+.013*sin(4*a+v*17);
 double h=.96+.036*rnd(gen)+.044*cos((x+y*2)*.94)+.024*sin(x*1.6)+.02*cos(101*a);
 h+=.08*sin(4*a+3*z)*sin(2.4*z)+.039*sin(9*a+z*2);
 double q=exp(-sq((z-.74)/.21));
 h+=q*(.08*sin(z*57+3.3*cos(2*a))+.046*sin(z*94+3.8*sin(5*a)));
 h-=.13*g((v-.03)/.1)+.09*g((v-.956)/.02);
 h+=.18*g((v-.995)/.025);
 rgba[0]=153*h;rgba[1]=178*h;rgba[2]=201*h;
 }
 for(int i=0;i<3;i++)rgba[i]=clamp(rgba[i]/255.f,0.f,1.f);
 fwrite(rgba,4,4,f);
 }
 fclose(f);
 }
}
