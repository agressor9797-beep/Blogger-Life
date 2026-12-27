vec3 panel67(vec3 p,vec3 axis,vec3 c,float grain67){
 if(axis.x<.97 || p.y<.16 || p.y>2.87 || p.x> -1.30)return c;
 // Dado rails along the sleep and study walls, clear of the door reveal.
 if(abs(p.x+4.78)>.006 && abs(p.x+1.36)>.006 && abs(p.x+1.48)>.006)return c;
 float edge=min(abs(fract(p.z/.39)-.5)*.39,abs(p.y-.865));
 float rail=1.-smoothstep(.012,.017,abs(p.y-.908));
 float groove=1.-smoothstep(.001,.005+min(.01,fwidth(p.z)),edge);
 float base=1.-smoothstep(.91,.92,p.y);
 vec3 paint=mix(c*vec3(1.065,1.01,.96),c*vec3(.56,.73,.75),base);
 paint*=1.-.19*groove*base+.095*(grain67-.5);
 paint=mix(paint,vec3(.89,.76,.55),rail);
 return paint*(.84+.16*smoothstep(.93,1.,p.y)+.16*base);
}
