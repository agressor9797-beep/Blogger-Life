import { T, V } from './mesh'

// Centre part, swept fringe and tapered locks. Blend head and chest
// weights over the neck so the ends stay over the shoulders when turning.
export function locks(root, skin, bones) {
  const positions = [],
    indices = [],
    weights = [],
    joints = [],
    tones = []
  const skeleton = skin.skeleton
  const head = skeleton.bones.indexOf(bones.head),
    spine = skeleton.bones.indexOf(bones.spine_03)
  const steps = 48,
    sides = 10
  for (const sign of [-1, 1]) {
    for (let strand = 0; strand < 3; strand++) {
      const off = strand * 0.009
      const curve = new T.CatmullRomCurve3(
        [
          [0.003 + off, 1.625, 0.058],
          [0.026 + off, 1.589, 0.12],
          [sign > 0 ? 0.052 + off : 0.072 + off, 1.519, 0.144 - off],
          [0.079 + off, 1.446, 0.122],
          [0.096 + off, 1.354, 0.106],
          [0.106 + off, 1.267, 0.148],
          [0.118 + off, 1.181, 0.173],
          [0.129 + off, 1.098, 0.145],
          [0.111 + off, 1.013 + off * 3, 0.124],
        ].map(([x, y, z]) => V(sign * x, y, z)),
      )
      const start = positions.length / 3
      for (let i = 0; i <= steps; i++) {
        const t = i / steps
        const u =
          t * (strand === 2 ? 0.62 : 1 - strand * 0.085 - (sign < 0 ? 0.12 : 0))
        const p = curve.getPoint(u)
        const w =
          (strand === 0 ? 0.023 : strand === 1 ? 0.013 : 0.004) *
          (0.13 + 0.87 * Math.sin(Math.PI * t) ** 0.54) *
          (1 - 0.96 * t ** 6)
        const blend = T.MathUtils.smoothstep(p.y, 1.29, 1.48)
        for (let j = 0; j < sides; j++) {
          const phase = (j * 2 * Math.PI) / sides
          positions.push(
            p.x + w * Math.cos(phase),
            p.y,
            p.z + w * 0.51 * Math.sin(phase),
          )
          weights.push(blend, 1 - blend, 0, 0)
          joints.push(head, spine, 0, 0)
          const l = 0.62 + 0.36 * Math.cos(phase * 3 + strand)
          tones.push(l, l, l)
          if (i) {
            const a = start + (i - 1) * sides + j,
              b = start + (i - 1) * sides + ((j + 1) % sides)
            indices.push(a, b, a + sides, b, b + sides, a + sides)
          }
        }
      }
    }
  }
  const g = new T.BufferGeometry()
  for (const [key, data] of Object.entries({
    position: positions,
    color: tones,
    skinWeight: weights,
  }))
    g.setAttribute(
      key,
      new T.Float32BufferAttribute(data, key === 'skinWeight' ? 4 : 3),
    )
  g.setAttribute('skinIndex', new T.Uint16BufferAttribute(joints, 4))
  g.setIndex(indices)
  g.computeVertexNormals()
  const mesh = new T.SkinnedMesh(
    g,
    new T.MeshStandardMaterial({ vertexColors: true, roughness: 0.48 }),
  )
  mesh.bind(skeleton, skin.bindMatrix)
  mesh.frustumCulled = false
  root.add(mesh)
  return mesh
}

// Belt and brushed-metal buckle follow the shorts through all morphs.
export function denim(m) {
  const compile = m.onBeforeCompile,
    key = m.customProgramCacheKey()
  const enabled = (m.userData.denim = { value: 0 })
  m.customProgramCacheKey = () => key + '-denim'
  m.onBeforeCompile = function (shader, renderer) {
    compile.call(this, shader, renderer)
    shader.uniforms.denim = enabled
    shader.vertexShader =
      'varying vec3 jeans;\n' +
      shader.vertexShader.replace(
        '#include <begin_vertex>',
        '#include <begin_vertex>\n jeans=position;',
      )
    shader.fragmentShader =
      'varying vec3 jeans; uniform float denim;\n' +
      shader.fragmentShader.replace(
        '#include <color_fragment>',
        `
  #include <color_fragment>
  if(denim>.5){
   float rise=.019*smoothstep(.025,.135,abs(jeans.x));
   float belt=smoothstep(.874,.878,jeans.y-rise);
   diffuseColor.rgb=mix(diffuseColor.rgb*vec3(.76,1.19,1.64),vec3(.016,.012,.021),belt);
   vec2 clasp=abs(jeans.xy-vec2(0.,.893));
   float box=max(clasp.x-.031,clasp.y-.019);
   float metal=1.-smoothstep(.002,.004,abs(box));
   diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.97,.72,.34),metal*step(.10,jeans.z));
  }`,
      )
  }
}

// The base body omits the abdomen. Keep the rigged fabric around the
// waist, trim away the sleeves and blend into the fitted upper panel.
export function corset(m, shoe) {
  const compile = m.onBeforeCompile,
    key = m.customProgramCacheKey()
  const mode = (m.userData.corset = { value: 0 })
  m.customProgramCacheKey = () => key + '-corset'
  m.onBeforeCompile = function (shader, renderer) {
    compile.call(this, shader, renderer)
    shader.uniforms.corset = mode
    if (shoe) {
      shader.fragmentShader =
        'uniform float corset;\n' +
        shader.fragmentShader.replace(
          '#include <metalnessmap_fragment>',
          `
   #include <metalnessmap_fragment>
   if(corset>.5) diffuseColor.rgb=vec3(.69,.71,.75)*(.74+sqrt(max(.0,dot(diffuseColor.rgb,vec3(.3,.6,.1)))));
   `,
        )
      return
    }
    shader.vertexShader =
      'varying vec3 panel;\n' +
      shader.vertexShader.replace(
        '#include <begin_vertex>',
        '#include <begin_vertex>\n panel=position;',
      )
    shader.fragmentShader =
      'varying vec3 panel; uniform float corset;\n' +
      shader.fragmentShader.replace(
        '#include <metalnessmap_fragment>',
        `
  #include <metalnessmap_fragment>
  if(corset>.5){
   float x=abs(panel.x);
   if(x>.165 || panel.y>1.174+.032*smoothstep(.02,.13,x)) discard;
   float fold=pow(.5+.5*cos(x*100.+panel.y*18.),6.);
   diffuseColor.rgb=vec3(.014,.011,.018)+vec3(.027)*fold;
   roughnessFactor=.48;
  }`,
      )
  }
}
