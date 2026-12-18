import { complexion } from './material'
import { headset } from './headset'
import { T, sin, clamp } from './mesh'
export const tones = [
    '#ffe2ce',
    '#f7c39f',
    '#e9a47e',
    '#c27d57',
    '#915339',
    '#603627',
    '#3d241f',
  ],
  eyes = [
    '#68402d',
    '#c48742',
    '#65904d',
    '#359b92',
    '#548aca',
    '#75869d',
    '#8666ab',
  ],
  hairs = [
    '#241c25',
    '#4c2928',
    '#894535',
    '#c66b3e',
    '#f3c677',
    '#eae4db',
    '#fa8baf',
    '#7166bc',
  ],
  colors = [
    '#9480ed',
    '#53cbbd',
    '#fb927c',
    '#fcd361',
    '#eaeafa',
    '#343049',
    '#4163bc',
    '#bb4166',
  ]
export const defaults = {
  name: 'Алиса',
  sex: 0,
  skin: 1,
  eye: 0,
  hair: 1,
  cut: 1,
  beard: 0,
  face: 45,
  eyeSize: 52,
  nose: 44,
  lips: 52,
  chin: 45,
  height: 48,
  weight: 38,
  muscle: 28,
  top: 0,
  bottom: 1,
  shoe: 2,
  extra: 0,
  color: 0,
  trousers: 5,
}
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
let models = []
const tint = (mesh, col, fac = 1) =>
  mesh.material.color.set(col).multiplyScalar(fac)
export async function load(sex) {
  if (models[sex]) return models[sex]
  let {
    scenes: [, root],
  } = await new GLTFLoader().loadAsync((sex ? 'male' : 'female') + '.glb')
  let bones = {},
    parts = {},
    anim = []
  root.traverse((o) => {
    if (o.isBone) bones[o.name] = o
    if (!o.isMesh) return
    let m = o.material,
      k = m.name
    parts[k] = o
    o.castShadow = true
    o.receiveShadow = true
    o.frustumCulled = false
    if (o.morphTargetDictionary) anim.push(o)
    m.roughness = k === 'eyes' ? 0.22 : k === 'skin' ? 0.64 : 0.8
    if (m.map) m.map.anisotropy = 2
    if (k === 'eyes') {
      m.side = T.FrontSide
      m.userData.iris = { value: new T.Color() }
      m.onBeforeCompile = (shader) => {
        shader.uniforms.iris = m.userData.iris
        shader.fragmentShader =
          'uniform vec3 iris;\n' +
          shader.fragmentShader.replace(
            '#include <map_fragment>',
            `
     vec4 raw=texture2D(map,vMapUv);
     vec2 q=vMapUv-(vMapUv.x>.5?vec2(.7078,.2792):vec2(.291,.6804));
     float radial=length(q);
     float val=dot(raw.rgb,vec3(.3,.57,.13));
     vec3 eye=mix(iris*(val*1.95+.016)*(1.-.55*smoothstep(.082,.107,radial)),vec3(val*1.22),smoothstep(.116,.128,radial));
     eye=mix(vec3(.006,.009,.017),eye,smoothstep(.056,.064,radial));
     eye+=vec3(2.05)*(1.-smoothstep(.013,.025,length(q-vec2(-.041,-.028))));
     eye+=vec3(.53)*(1.-smoothstep(.004,.012,length(q-vec2(.037,.045))));
     diffuseColor*=vec4(eye,raw.a);`,
          )
      }
    }
    if (k === 'lashes' && sex) m.opacity = 0.57
    if (k === 'lashes' || k === 'brows') {
      m.transparent = true
      m.alphaTest = 0.07
      m.depthWrite = false
      o.renderOrder = 2
    }
    if (k === 'skin') {
      o.userData.original = o.geometry.index.array.slice()
      complexion(m, sex)
    }
    if (
      k.startsWith('hair') ||
      k === 'brows' ||
      k.startsWith('top') ||
      k.startsWith('pants')
    ) {
      let hair = k.startsWith('hair') || k === 'brows'
      m.onBeforeCompile = (shader) => {
        shader.fragmentShader = shader.fragmentShader.replace(
          '#include <map_fragment>',
          `
    vec4 printColor=texture2D(map,vMapUv);
    float luma=dot(printColor.rgb,vec3(.30,.58,.12));
    diffuseColor*=vec4(vec3(pow(luma,${hair ? '0.8' : '0.68'})),printColor.a);`,
        )
      }
      m.customProgramCacheKey = () => (hair ? 'hair' : 'cloth')
    }
  })
  let height = sex ? 1.8 : 1.67
  parts.phones = headset(bones.head, sex)
  const model = { root, parts, bones, anim, height }
  models[sex] = model
  return model
}
function morph(o, key, val) {
  let i = o.morphTargetDictionary?.[key]
  if (i !== undefined) o.morphTargetInfluences[i] = val
}
export function avatar(a) {
  const { root, bones: b, parts: p, anim, height } = models[a.sex]
  const size = 0.95 + 0.00135 * a.height
  root.scale.setScalar((size * 1.86) / height)
  root.position.y = 0.024
  for (let [key, which] of Object.entries({
    hair: a.cut,
    top: a.top,
    pants: a.bottom,
    shoe: a.shoe,
  })) {
    for (let i = 0; i < 4; i++) if (p[key + i]) p[key + i].visible = i === which
  }
  p.glass.visible = a.extra === 2
  p.phones.visible = a.extra === 1
  p.skin.material.userData.facial.value = a.beard
  p.skin.material.userData.tone.value.set(hairs[a.hair])
  p.eyes.material.userData.iris.value.set(eyes[a.eye])
  const skin = p.skin,
    geo = skin.geometry,
    verts = geo.attributes.position,
    indices = skin.userData.original
  let filtered = []
  for (let i = 0; i < indices.length; i += 3) {
    let j = indices[i],
      y = verts.getY(j) / (a.sex ? 1.76 : 1.61),
      x = Math.abs(verts.getX(j)) / (a.sex ? 1.76 : 1.61)
    if (y < 0.528 && y > (a.bottom === 2 ? 0.472 : 0.061) && x < 0.157) continue
    if (
      y > 0.467 &&
      y < (a.top === 2 ? 0.755 : 0.818) &&
      x > 0.068 &&
      a.top !== 1 &&
      x < 0.244
    )
      continue
    if (a.top === 1 && y > 0.73 && y < 0.797 && x < 0.132) continue
    if (y > 0.7 && y < 0.788 && x < 0.093 && a.top !== 2) continue
    filtered.push(indices[i], indices[i + 1], indices[i + 2])
  }
  geo.index.array.set(filtered)
  geo.setDrawRange(0, filtered.length)
  geo.index.needsUpdate = true
  tint(p.glass, '#353342')
  tint(
    p.skin,
    [
      '#fffafa',
      '#ffeadd',
      '#ffceaa',
      '#edb18e',
      '#b18062',
      '#884f37',
      '#603727',
    ][a.skin],
    1.07,
  )
  for (let i = 0; i < 4; i++)
    tint(p['hair' + i], hairs[a.hair], [10, 12, 8, 7][i])
  tint(p.brows, hairs[a.hair > 4 ? 1 : a.hair], 1.7)
  tint(p['top' + a.top], colors[a.color], [2.05, 1.8, 9.2][a.top])
  tint(p['pants' + a.bottom], colors[a.trousers], [3, 4, 3][a.bottom])
  for (let o of anim)
    for (let [k, v] of Object.entries({
      face: (a.face - 50) * 0.008,
      eyeSize: (a.eyeSize - 50) * 0.009,
      nose: (a.nose - 50) * 0.011,
      lips: (a.lips - 50) * 0.008,
      chin: (a.chin - 50) * 0.012,
      weight: (a.weight - 38) * 0.0053,
      muscle: (a.muscle - 28) * 0.009,
    }))
      morph(o, k, v)
  let lag = 0,
    velocity = 0,
    lastTurn = 0
  function pose(t, dt = 0.016, turn = 0) {
    let force = clamp((turn - lastTurn) * 1.8, -0.25, 0.25)
    lastTurn = turn
    for (let i = 0; i < 5; i++) {
      velocity += (((force - lag) * 105 - velocity * 13) * dt) / 5
      lag += (velocity * dt) / 5
    }
    for (let key of ['hair1', 'hair3']) p[key].position.x = lag * 0.024
    let shift = sin(t * 1.21),
      breath = sin(t * 2.15),
      sway = sin(t * 0.72)
    let blink = Math.max(0, 1 - Math.abs((t % 3.81) - 2.85) * 8.5)
    blink = blink * blink * (3 - 2 * blink) - 0.035 * (1 - blink)
    for (let m of anim) {
      morph(m, 'blink', blink)
      morph(m, 'smile', 0.49 + shift * 0.15)
      morph(m, 'brow', 0.12 + 0.043 * breath)
    }
    // Shift the hips over the planted feet, with a counter-rotation at the spine.
    let lean = 0.023 * sin(t * 0.71) + 0.011
    b.pelvis.position.x = lean
    b.pelvis.rotation.set(0, 0.034 * shift, 0.022 * shift)
    b.spine_01.rotation.z = -lean * 1.46 - 0.02 * shift
    b.spine_02.rotation.set(0.008 * breath, 0.043 * sway, 0.021 * shift)
    b.spine_03.rotation.x = 0.014 * breath
    b.neck_01.rotation.y = 0.035 * shift
    b.head.rotation.set(
      0.012 + 0.031 * shift,
      -0.106 * sway,
      0.04 * sin(t * 1.8),
    )
    for (let s of [-1, 1]) {
      const side = s > 0 ? '_l' : '_r'
      b['upperarm' + side].rotation.set(
        0.3 + shift * 0.057 + s * 0.046,
        0.01,
        -s * (0.493 + 0.053 * a.sex + 0.016 * breath + 0.024 * s * shift),
      )
      b['lowerarm' + side].rotation.set(
        0.114 + 0.035 * breath,
        s * 0.095,
        -s * 0.025,
      )
      b['hand' + side].rotation.set(0.326, -s * 0.14, -s * 0.05)
      for (let finger of ['index', 'middle', 'ring', 'pinky'])
        for (let i = 1; i <= 3; i++)
          b[finger + '_0' + i + side].rotation.z =
            -s * (0.199 + i * 0.03 + 0.048 * breath)
      b['thigh' + side].rotation.y = -0.027 * shift + s * 0.04
      b['thigh' + side].rotation.z =
        -s * (a.sex ? 0.033 : 0.057) - lean / 0.84 - 0.022 * shift
      b['foot' + side].rotation.z = lean / 0.84
    }
  }
  pose(0)
  return { root, pose, size }
}
