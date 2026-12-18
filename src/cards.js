import { T } from './mesh'

// One reusable fibre mask. Mipmaps average subpixel hairs in full-body views.
let atlas
function fibres() {
  if (atlas) return atlas
  const w = 128,
    h = 256,
    pixels = new Uint8Array(w * h * 4)
  for (let y = 0; y < h; y++)
    for (let x = 0; x < w; x++) {
      const t = y / h,
        u = (x + 0.5) / w
      const q =
        u + 0.025 * Math.sin(t * 7 + u * 5) + 0.013 * Math.sin(t * 13 - u * 3)
      const line = Math.sin(q * 155 + Math.sin(q * 85) * 2 + t * 3)
      const group = Math.sin(q * 25 + t * 3)
      const fade = Math.min(1, Math.max(0, (1 - t - 0.06 * group) * 8))
      const alpha = T.MathUtils.smoothstep(
        Math.min(u, 1 - u) + 0.06 * group + 0.035 * line,
        0.025,
        0.25,
      )
      const v = 175 + 27 * line + 24 * group + 15 * Math.cos(q * 257)
      const shade = Math.min(255, v)
      pixels.set(
        [shade, shade, shade, Math.round(255 * alpha * fade)],
        4 * (y * w + x),
      )
    }
  atlas = new T.DataTexture(pixels, w, h)
  atlas.anisotropy = 4
  atlas.generateMipmaps = true
  atlas.minFilter = T.LinearMipmapLinearFilter
  atlas.magFilter = T.LinearFilter
  atlas.needsUpdate = true
  return atlas
}

export function cardMaterial() {
  const material = new T.MeshStandardMaterial({
    map: fibres(),
    side: T.DoubleSide,
    vertexColors: true,
    roughness: 0.72,
    alphaTest: 0.43,
  })
  const { userData } = material
  for (const key of ['sway', 'shape', 'dye'])
    userData[key] = { value: new T.Vector4() }
  userData.scalp = { value: new T.Color() }
  material.onBeforeCompile = (shader) => {
    for (const key of ['sway', 'shape', 'dye'])
      shader.uniforms[key] = userData[key]
    shader.uniforms.scalp = userData.scalp
    const common =
      'uniform vec4 shape; varying vec2 crown; varying float strandHeight; varying vec3 vAxis;\n'
    shader.vertexShader =
      common +
      'uniform vec4 sway; attribute vec2 strandInfo; attribute vec3 strandAxis;\n' +
      shader.vertexShader.replace(
        '#include <begin_vertex>',
        `
   #include <begin_vertex>
   vAxis=mat3(modelViewMatrix)*mat3(skinMatrix)*strandAxis;
   strandHeight=position.y;
   float part=smoothstep(.04,.12,position.z)*smoothstep(1.52,1.603,position.y);
   crown=vec2(position.x+.009*part,position.z);
   float front=strandInfo.x;
   float side=step(0.,position.x);
   float fall=front*(1.-smoothstep(1.11,1.48,position.y));
   float tip=1.-smoothstep(1.11,1.33,position.y);
   float lag=mix(mix(sway.x,sway.y,side),mix(sway.z,sway.w,side),tip);
   transformed.y-=(shape.x-.5)*.24*fall*tip;
   transformed.x+=fall*(lag*(1.+.22*strandInfo.y)+sign(position.x)*.036*(shape.y-.5));
   transformed.z+=fall*(.012*shape.y+abs(lag)*.42);
   // Approximate rounded shoulder envelope in bind space.
   float shoulder=1.-smoothstep(.015,.134,abs(position.y-1.305));
   transformed.z=mix(transformed.z,max(transformed.z,.135-.55*max(0.,abs(transformed.x)-.08)),front*shoulder);
   transformed+=normal*.006*(shape.y-.5)*front;
   `,
      )
    shader.fragmentShader =
      common +
      'uniform vec4 dye; uniform vec3 scalp;\n' +
      shader.fragmentShader
        .replace(
          '#include <map_fragment>',
          `
   vec4 fibres=texture2D(map,vMapUv);
   float silk=smoothstep(.35,.91,fibres.r);
   float fade=1.-smoothstep(1.095,1.38,strandHeight+.018*(silk-.5));
   diffuseColor.rgb=mix(diffuseColor.rgb,dye.rgb,dye.a*fade)*fibres.rgb;
   diffuseColor.rgb*=1.-shape.w*.72*smoothstep(1.39,1.63,strandHeight);
   float roots=smoothstep(1.562,1.58,strandHeight)*smoothstep(.035,.128,crown.y);
   float gap=abs(crown.x+.00058*sin(275.*crown.y)+.00065*(silk-.5));
   float parting=roots*(1.-smoothstep(.00015,.00175,gap));
   diffuseColor.rgb*=1.-.32*roots*(1.-smoothstep(.001,.013,gap));
   diffuseColor.rgb=mix(diffuseColor.rgb,scalp*vec3(.39,.28,.25),parting*.31);
   // Compress pale highlights without changing the hue of dark hair.
   float peak=max(diffuseColor.r,max(diffuseColor.g,diffuseColor.b));
   diffuseColor.rgb/=1.+.65*max(0.,peak-.25);
   diffuseColor.a*=fibres.a*(.67+.68*shape.z);
   `,
        )
        .replace(
          '#include <lights_fragment_end>',
          `
   #include <lights_fragment_end>
   vec3 axis=normalize(vAxis);
   vec3 halfLight=normalize(vec3(-.32,.56,1.67));
   float tilt=dot(axis,halfLight);
   // Broad reflection and a weaker shifted sheen along each fibre.
   float ribbon=pow(max(0.,1.-tilt*tilt),6.);
   float glint=pow(max(0.,1.-(tilt-.135)*(tilt-.135)),30.);
   float facing=max(0.,dot(normal,halfLight));
   reflectedLight.directSpecular*=.14;
   reflectedLight.directSpecular+=sqrt(diffuseColor.rgb)*facing*(vec3(.23,.25,.29)*ribbon*(.45+.65*silk)+vec3(.12,.105,.094)*glint*silk);`,
        )
  }
  return material
}
