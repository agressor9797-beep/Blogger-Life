shader_type spatial;
uniform vec3 dye : source_color;
uniform sampler2D knit : repeat_enable, filter_linear;
uniform bool bra;
uniform bool high_cut;
varying float rest_z;
void vertex(){
 rest_z=COLOR.r-.5;
 VERTEX+=NORMAL*.0028;
}
void fragment(){
 float x=UV2.x;
 float y=UV2.y;
 float front=smoothstep(-.075,.07,rest_z);
 float edge;
 float band;
 float accent;
 if(y>1.10){
  if(!bra || x>.167 || y>1.43) discard;
  float cup=1.233+.072*smoothstep(.0,.089,x)-.087*smoothstep(.089,.161,x);
  float top=mix(1.206+.018*smoothstep(.06,.13,x),cup,front);
  float strap=.009-abs(x-(.087+.010*smoothstep(1.24,1.39,y)));
  edge=min(y-1.144,max(top-y,strap));
  band=y-1.166;
  accent=abs(length(vec2(x-.072,(y-1.244)*.93))-.073);
 }else{
  if(!high_cut)discard;
  float top=1.057-.037*(1.-smoothstep(.0,.156,x));
  float width=mix(.018,.064,front);
  float cut=.785+.237*smoothstep(.0,1.,clamp(x/width*.44,0.,1.));
  float bottom=min(cut,top-.026);
  edge=min(top-y,y-bottom);
  band=top-y-.019;
  accent=abs(top-y-.006);
 }
 if(edge<0.) discard;
 float piping=1.-smoothstep(.001,.0035,edge);
 float trim=1.-smoothstep(.0007,.0024,abs(band));
 float detail=1.-smoothstep(.0006,.002,accent);
 float weave=texture(knit,UV2*5.).b;
 vec3 tint=mix(dye,vec3(.76,.46,.28),.38);
 ALBEDO=mix(dye*(.9+.17*weave),tint,.62*piping+.43*trim+.28*detail);
 ROUGHNESS=.435+.085*weave-.075*piping;
 RIM=.15;
 RIM_TINT=.9;
 SPECULAR=.32;
}
