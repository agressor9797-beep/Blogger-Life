import { T } from './mesh'

// Strand colour, local sheen, tip length and edge opacity. Mipmaps filter
// individual fibres into soft groups at full-body camera distances.
function silkTexture() {
  const w = 512,
    h = 512,
    pixels = new Uint8Array(w * h * 4)
  for (let x = 0; x < w; x++) {
    const u = (x + 0.5) / w
    const noise = Math.sin(x * 217.91) * 43758.54
    const rand = noise - Math.floor(noise)
    const group = Math.sin(u * 32 + 2.3 * Math.sin(u * 13))
    const end = 0.896 + 0.037 * group + 0.062 * rand
    for (let y = 0; y < h; y++) {
      const v = y / h
      const sheen =
        0.5 + 0.5 * Math.sin(u * 108 + v * 5 + 2.4 * Math.sin(u * 40 - v * 7))
      const q = 0.605 + 0.042 * group + 0.26 * rand + 0.04 * sheen
      const taper = 1 - T.MathUtils.smoothstep(v, end - 0.048, end + 0.022)
      const edge = T.MathUtils.smoothstep(
        Math.min(u, 1 - u),
        0.001,
        0.038 + 0.018 * rand,
      )
      pixels.set(
        [255 * q, 255 * sheen, 255 * taper, 255 * edge],
        (y * w + x) * 4,
      )
    }
  }
  const map = new T.DataTexture(pixels, w, h)
  map.generateMipmaps = true
  map.minFilter = T.LinearMipmapLinearFilter
  map.magFilter = T.LinearFilter
  map.anisotropy = 4
  map.needsUpdate = true
  return map
}
export function hairMaterial() {
  const m = new T.MeshStandardMaterial({
    map: silkTexture(),
    side: T.DoubleSide,
    transparent: true,
    alphaTest: 0.025,
    roughness: 0.72,
  })
  m.forceSinglePass = true
  const uniforms = m.userData
  for (const key of ['shape', 'sway', 'dye'])
    uniforms[key] = { value: new T.Vector4() }
  uniforms.scalp = { value: new T.Color() }
  m.onBeforeCompile = (shader) => {
    Object.assign(shader.uniforms, uniforms)
    const common =
      'uniform vec4 shape; varying vec3 flow; varying vec3 panel;\n'
    shader.vertexShader =
      common +
      'attribute vec3 strandAxis; attribute vec3 strandInfo; uniform vec4 sway;\n' +
      shader.vertexShader.replace(
        '#include <begin_vertex>',
        `
      #include <begin_vertex>
      panel=strandInfo;
      flow=mat3(modelViewMatrix)*mat3(skinMatrix)*strandAxis;
      float rightSide=step(0.,panel.x);
      float fall=smoothstep(.56,.93,uv.y);
      float lag=mix(mix(sway.x,sway.y,rightSide),mix(sway.z,sway.w,rightSide),fall);
      // Both sides of the rear seam follow the same spring.
      lag=mix(lag,.5*(sway.x+sway.y),panel.y*smoothstep(.72,1.,uv.x));
      float loose=smoothstep(.56,.82,uv.y);
      float width=shape.y-.5;
      float front=1.-panel.y;
      transformed.x+=loose*lag*(1.-.3*panel.y);
      transformed.x+=panel.x*front*(width*.031*fall+(shape.z-.5)*.032*(uv.x-.5)*loose);
      transformed.y-=front*(shape.x-.5)*.23*fall;
      transformed.z+=front*(width*.012+abs(lag)*.42)*loose;
      float shoulder=1.-smoothstep(.01,.1,abs(transformed.y-1.28));
      transformed.z=mix(transformed.z,max(transformed.z,.143),front*shoulder);
    `,
      )
    shader.fragmentShader =
      common +
      'uniform vec4 dye; uniform vec3 scalp;\n' +
      shader.fragmentShader
        .replace(
          '#include <map_fragment>',
          `
      vec2 st=vMapUv;
      float u=st.x;
      float t=st.y;
      float twist=sin(t*10.+u*12.+panel.x)*.012+sin(t*6.-u*21.)*.005;
      st.x+=twist*sin(3.14159*u);
      vec4 strand=texture2D(map,st);
      float edge=mix(strand.a,1.,panel.y*smoothstep(.85,1.,u));
      float join=mix(smoothstep(.9,1.,u),1.-smoothstep(0.,.1,u),panel.y);
      edge=mix(edge,1.,join*(1.-smoothstep(.56,.66,t)));
      edge=mix(1.,edge,smoothstep(.0,.08,t));
      if(panel.z>.5) edge=sin(3.14159*u)*(.36+.45*strand.g)*smoothstep(.06,.22,t);
      diffuseColor.a*=edge*mix(strand.b,1.,1.-smoothstep(.69,.78,t));
      vec3 tone=mix(diffuseColor.rgb,dye.rgb,dye.a*smoothstep(.53,.87,t+.03*strand.g));
      float root=1.-smoothstep(0.,.32,t);
      tone*=1.-(.26+.58*shape.w)*root;
      float seam=1.-smoothstep(.0004,.004+.003*strand.g,t);
      tone=mix(tone,scalp*.12,seam*(1.-smoothstep(.16,.42,u))* (1.-panel.y));
      diffuseColor.rgb=tone*strand.r;
    `,
        )
        .replace(
          '#include <output_fragment>',
          `
      vec3 axis=normalize(flow);
      float d=dot(axis,normalize(vec3(-.21,.47,1.)))+.03*(strand.g-.5);
      float soft=exp(-8.*d*d);
      float fine=exp(-48.*(d-.13)*(d-.13));
      float face=abs(dot(normal,normalize(vec3(-.3,.46,1.))));
      float light=.43+.42*face+.15*soft;
      vec3 shine=vec3(.21,.22,.26)*soft+vec3(.19,.2,.23)*fine;
      outgoingLight=diffuseColor.rgb*light+sqrt(diffuseColor.rgb)*shine*(.6+.51*strand.g)*face;
      #include <output_fragment>
    `,
        )
  }
  return m
}
