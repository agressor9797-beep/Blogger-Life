import { T } from './mesh'

// Rest coordinates in millimetres. Masks follow the same vertices as the face morphs.
export function complexion(m, sex) {
  m.userData.midnight={value:0}
  m.userData.freckles = { value: 0 }
  m.userData.makeup = { value: 0 }
  m.userData.tattoo = { value: 0 }
  m.userData.facial = { value: 0 }
  m.userData.tone = { value: new T.Color() }
  m.customProgramCacheKey = () => 'skin' + sex
  m.onBeforeCompile = (shader) => {
    shader.uniforms.midnight=m.userData.midnight
    shader.uniforms.freckles = m.userData.freckles
    shader.uniforms.makeup = m.userData.makeup
    shader.uniforms.tattoo = m.userData.tattoo
    shader.uniforms.facial = m.userData.facial
    shader.uniforms.tone = m.userData.tone
    shader.vertexShader =
      'attribute vec3 faceRest; varying vec3 rest;\n' +
      shader.vertexShader.replace(
        '#include <begin_vertex>',
        `
  #include <begin_vertex>
  rest=(faceRest-vec3(0.,${sex ? '1.601' : '1.469'},${sex ? '0.047' : '0.041'}))*${sex ? '900.' : '1000.'};`,
      )
    shader.fragmentShader =
      'varying vec3 rest; uniform float midnight,freckles,facial,makeup,tattoo; uniform vec3 tone;\n' +
      shader.fragmentShader.replace(
        '#include <map_fragment>',
        `
   #include <map_fragment>
   vec3 r=vec3(abs(rest.x),rest.y,rest.z);
   float cheeks=1.-smoothstep(4.,33.,length((r.xy-vec2(44.,-3.))*vec2(.82,1.3)));
   diffuseColor.rgb*=mix(vec3(1.),vec3(1.03,.79,.82),cheeks*smoothstep(45.,80.,r.z));
   float socket=length((r.xy-vec2(32.,31.))/vec2(24.,16.));
   diffuseColor.rgb*=1.-.10*(1.-smoothstep(.5,1.3,socket))*smoothstep(45.,74.,r.z);
   float lips=(1.-smoothstep(.72,1.14,length((r.xy-vec2(0.,-37.))/vec2(24.,10.))))*smoothstep(80.,94.,r.z);
   diffuseColor.rgb*=mix(vec3(1.),vec3(.97,.72,.77),lips*${sex ? '.4' : '1.'});
   float noseTip=1.-smoothstep(3.,17.,length(r.xy-vec2(0.,-9.)));
   diffuseColor.rgb*=mix(vec3(1.),vec3(1.02,.87,.86),noseTip*smoothstep(88.,108.,r.z));
   diffuseColor.rgb*=1.-.14*lips*(1.-smoothstep(.5,2.7,abs(r.y+37.)));
   // Rest-space details stay attached during facial animation.
   float faceZone=smoothstep(52.,82.,r.z)*(1.-smoothstep(74.,99.,abs(r.y)));
   float lowerLip=1.-smoothstep(.35,1.,length((r.xy-vec2(0.,-41.))/vec2(16.,4.)));
   diffuseColor.rgb*=1.+faceZone*lowerLip*vec3(.11,.065,.065);
   float warmth=1.-smoothstep(.1,1.,length((r.xy-vec2(31.,17.))/vec2(21.,8.)));
   diffuseColor.rgb*=1.-faceZone*warmth*vec3(.02,.07,.06);
   if(freckles>0.){
     vec2 grid=rest.xy/4.5;
     vec2 id=floor(grid);
     vec3 hash=fract(vec3(id.xyx)*vec3(.1031,.1030,.0973));
     hash+=dot(hash,hash.yzx+33.33);
     hash=fract((hash.xxy+hash.yzz)*hash.zyx);
     float dist=length(fract(grid)-.23-.54*hash.xy);
     float spot=1.-smoothstep(.055,.16+.09*hash.z,dist);
     float mask=(1.-smoothstep(.32,1.,length((r.xy-vec2(26.,3.))/vec2(40.,22.))))*smoothstep(49.,80.,r.z);
     diffuseColor.rgb*=1.-vec3(.39,.55,.63)*mask*spot*smoothstep(0.,.26,freckles-.72*hash.z);
   }
   if(makeup>.5){
     float shade=(1.-smoothstep(.42,1.05,length((r.xy-vec2(34.,39.))/vec2(24.,12.))))*smoothstep(50.,80.,r.z);
     vec3 shadow=makeup<1.5?vec3(.71,.35,.32):vec3(.37,.2,.56);
     diffuseColor.rgb*=mix(vec3(1.),shadow,shade*.48);
     diffuseColor.rgb*=mix(vec3(1.),makeup<1.5?vec3(.91,.70,.74):vec3(.79,.12,.32),lips);
   }
   if(tattoo>.5){
     vec2 q=rest.xy-vec2(46.,4.);
     float diamond=abs(q.x)+abs(q.y)*.72;
     float ink=tattoo<1.5?abs(diamond-3.8):min(length(q),min(length(q+vec2(4.,2.)),length(q-vec2(4.,2.))));
     diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.023,.017,.041),.88*(1.-smoothstep(.7,1.45,ink))*smoothstep(52.,70.,r.z));
   }
   if(facial>.5 && r.y> -91. && r.y<24. && r.x<86.){
   vec2 follicle=vec2(rest.x+.16*r.y*sign(rest.x),r.y+.34*r.z);
   vec2 cell=follicle*vec2(1.37,.79);
   vec2 id=floor(cell);
   float strands=fract(sin(dot(id,vec2(12.9898,78.233)))*43758.);
   vec2 fibre=fract(cell)-.5;
   fibre.x+=.38*(strands-.5)+.2*fibre.y;
   float coverage=1.-smoothstep(.14,.37,length(fibre*vec2(1.33,.68)));
   coverage=mix(coverage,.29,smoothstep(.25,1.2,fwidth(cell.x)));
   float upper=1.-smoothstep(.63,1.09,length((r.xy-vec2(9.,-24.-.43*max(r.x-12.,0.)))/vec2(19.,5.9)));
   float line=-51.+r.x*.57+4.*sin(.079*r.x)+3.*strands;
   float jaw=(1.-smoothstep(line-6.,line+7.,r.y))*smoothstep(-86.,-61.,r.y);
   jaw=max(jaw,smoothstep(56.,70.,r.x)*(1.-smoothstep(-9.,15.,r.y)));
   jaw*=smoothstep(17.,36.,r.z)*smoothstep(16.,28.,length((r.xy-vec2(0.,-37.))*vec2(1.,1.45)));
   float stubble=max(upper*smoothstep(80.,97.,r.z),jaw*step(2.,facial));
   vec3 tint=tone*(.36+strands*.5)+vec3(.013,.009,.008);
   diffuseColor.rgb=mix(diffuseColor.rgb,tint,stubble*(.5+.32*coverage+.14*strands));
   }
   if(midnight>.5){
     float y=r.y+1469.;
     float neck=mix(1180.,1120.,smoothstep(-15.,50.,r.z));
     float inner=max(0.,(y-neck)*.40);
     float outer=mix(159.,106.,smoothstep(1180.,1320.,y));
     float edge=min(r.x-inner,outer-r.x);
     float suit=smoothstep(815.,826.,y)*(1.-smoothstep(1342.,1350.,y));
     suit*=smoothstep(-1.3,1.3,min(max(neck-y,r.x-inner),outer-r.x));
     vec3 satin=vec3(.014,.011,.018)+vec3(.027)*pow(.5+.5*cos(r.x*.10+y*.018),6.);
     satin+=vec3(.046)*(1.-smoothstep(0.,4.,abs(edge)))*smoothstep(neck,neck+26.,y);
     diffuseColor.rgb=mix(diffuseColor.rgb,satin,suit);
     float band=smoothstep(1371.,1373.,y)*(1.-smoothstep(1386.,1388.,y));
     diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.009,.007,.012),band);
   }
  `,
      )
  }
}
