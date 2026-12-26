shader_type spatial;
global uniform float atelier_texture_bias;
uniform vec3 dye : source_color;
uniform sampler2D knit : repeat_enable, filter_linear_mipmap;
varying float depth;
void vertex(){
 depth=VERTEX.z;
 // A separate shell follows the animated surface, including its body morphs.
 // Include the compressed foundation waistband, tapering naturally into the thigh.
 float lining=smoothstep(.782,.879,UV2.y)*(1.-smoothstep(1.055,1.078,UV2.y));
 VERTEX+=NORMAL*(.0024+.0058*lining);
 // A shallow textile bridge across the central leg opening.
 float saddle=exp(-pow(UV2.x/.047,4.))*exp(-pow(abs(UV2.y-.852)/.034,4.));
 VERTEX.z+=saddle*.007*smoothstep(.004,.057,VERTEX.z);
 VERTEX.z-=saddle*.006*(1.-smoothstep(-.069,-.014,VERTEX.z));
 VERTEX.y-=saddle*.003;
}
void fragment(){
 float x=UV2.x;
 float y=UV2.y;
 if(y<.128 || y>1.073)discard;
 float back=1.-smoothstep(-.075,.012,depth);
 float side=smoothstep(.108,.177,x);
 float curve=.987+.052*smoothstep(.0,.157,x);
 float band=mix(1.008,curve,back);
 float edge=abs(y-band);
 float aa=max(.0006,fwidth(y)*.65);
 float seam=1.-smoothstep(.001,.002+aa,edge);
 float panel=abs(depth+.033+.04*smoothstep(.47,.86,y));
 float piping=(1.-smoothstep(.001,.003+aa,panel))*smoothstep(.077,.129,x);
 float rib=texture(knit,vec2(x,y)*4.,atelier_texture_bias).b;
 float hem=min(abs(y-1.063),abs(y-.143));
 float stitch=1.-smoothstep(.0008,.0016+aa,hem);
 float zone=smoothstep(band-aa,band+aa,y);
 float shade=1.-.24*zone-.18*side+.16*(rib-.5);
 shade+=.09*back*smoothstep(.77,.89,y)*(1.-zone);
 shade-=.32*seam+.22*stitch;
 vec3 trim=mix(dye,vec3(.62,.54,.67),.18);
 ALBEDO=mix(dye*shade,trim,.56*piping*(1.-zone));
 ROUGHNESS=.74+.065*zone+.048*(rib-.5);
 SPECULAR=.19;
}
