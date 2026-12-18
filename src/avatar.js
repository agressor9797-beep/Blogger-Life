import {
  surfaceShader,
  surfaceSet,
  applySurfaces,
  detachSurfaces,
} from './surfaces'
import { details, necklace } from './details'
import { fitBody, hairSolver } from './fit'
import { gesture } from './motion'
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
  hatStyle: 0,
  phones: 0,
  glasses: 0,
  earrings: 0,
  watch: 0,
  chain: 0,
  hat: 0,
  makeup: 0,
  tattoo: 0,
  mood: 0,
  shoulders: 50,
  waist: 50,
  hips: 50,
  color: 0,
  trousers: 5,
}
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
let models = []
const tint = (mesh, col, fac = 1) =>
  mesh.material.color.set(col).multiplyScalar(fac)
const loading = []
function load(sex) {
  if (models[sex]) return models[sex]
  return (loading[sex] ??= loadModel(sex).finally(() => {
    loading[sex] = null
  }))
}
async function loadModel(sex) {
  let {
    scenes: [, root],
  } = await new GLTFLoader().loadAsync((sex ? 'male' : 'female') + '.glb')
  let bones = {},
    parts = {},
    anim = []
  function register(o) {
    if (o.isBone) bones[o.name] = o
    if (!o.isMesh) return
    let m = o.material,
      k = m.name
    parts[k] = o
    o.castShadow = true
    o.receiveShadow = true
    o.frustumCulled = false
    o.visible = false
    if (o.morphTargetDictionary) anim.push(o)
    m.roughness =
      k === 'eyes'
        ? 0.25
        : k === 'skin'
          ? 0.61
          : k.startsWith('hair')
            ? 0.51
            : 0.85
    if (m.map) m.map.anisotropy = 2
    if (k === 'eyes') {
      m.roughness = 0.32
      m.side = T.FrontSide
      m.userData.gaze = { value: new T.Vector2() }
      m.userData.iris = { value: new T.Color() }
      m.onBeforeCompile = (shader) => {
        shader.uniforms.gaze = m.userData.gaze
        shader.uniforms.iris = m.userData.iris
        shader.fragmentShader =
          'uniform vec3 iris; uniform vec2 gaze;\n' +
          shader.fragmentShader.replace(
            '#include <map_fragment>',
            `
     vec4 raw=texture2D(map,vMapUv-gaze);
     vec2 q=vMapUv-gaze-(vMapUv.x>.5?vec2(.7078,.2792):vec2(.291,.6804));
     float radial=length(q);
     float val=dot(raw.rgb,vec3(.3,.57,.13));
     vec3 eye=mix(iris*(val*2.15+.016)*(1.-.55*smoothstep(.082,.107,radial)),vec3(val*1.22),smoothstep(.116,.128,radial));
     eye=mix(vec3(.006,.009,.017),eye,smoothstep(.056,.064,radial));
     float angle=atan(q.y,q.x);
     float spokes=sin(77.*angle+2.*sin(18.*angle)+radial*82.);
     eye*=1.+.14*spokes*smoothstep(.058,.068,radial)*(1.-smoothstep(.096,.12,radial));
     eye*=.81+.24*smoothstep(-.07,.06,q.y);
     vec2 reflection=q+gaze*.65;
     eye+=vec3(1.46,1.52,1.6)*(1.-smoothstep(.008,.021,length((reflection-vec2(-.038,-.038))*vec2(.73,1.35))));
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
      // Couple the smile to cheek lift and gentle lower-lid contraction.
      const geo = o.geometry,
        pos = geo.attributes.position
      const smile = geo.morphAttributes.position[o.morphTargetDictionary.smile]
      const f = sex ? 1.09 : 1
      for (let i = 0; i < pos.count; i++) {
        const x = pos.getX(i) / f,
          y = (pos.getY(i) - (sex ? 1.601 : 1.469)) / f,
          z = pos.getZ(i) / f
        const cheek =
          Math.exp(
            -(
              ((Math.abs(x) - 0.044) / 0.025) ** 2 +
              ((y + 0.003) / 0.019) ** 2
            ),
          ) * T.MathUtils.smoothstep(z, 0.075, 0.105)
        smile.setY(i, smile.getY(i) + 0.004 * cheek)
        smile.setZ(i, smile.getZ(i) + 0.002 * cheek)
      }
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
    float fiber=${hair ? '1.+.07*sin(vMapUv.x*1591.+5.*sin(vMapUv.y*31.)+sin(vMapUv.x*517.))*(1.-smoothstep(.0008,.003,fwidth(vMapUv.x)))' : '1.+.053*sin(vMapUv.x*1190.)*sin(vMapUv.y*1330.)*(1.-smoothstep(.001,.003,fwidth(vMapUv.x)))'};
    diffuseColor*=vec4(vec3(pow(luma,${hair ? '0.8' : '0.68'})*fiber),printColor.a);
    diffuseColor.rgb=diffuseColor.rgb/(1.+.32*max(0.,max(diffuseColor.r,max(diffuseColor.g,diffuseColor.b))-.45));`,
        )
      }
      m.customProgramCacheKey = () => (hair ? 'hair' : 'cloth')
    }
    surfaceShader(m, k)
  }
  root.traverse(register)
  for (const key of ['skin', 'eyes', 'brows', 'lashes'])
    parts[key].visible = true
  Object.assign(parts, details(bones, sex))
  let height = sex ? 1.8 : 1.67
  parts.phones = headset(bones.head, sex)
  const model = {
    root,
    parts,
    bones,
    anim,
    height,
    register,
    pending: new Map(),
    cache: new Set(),
  }
  models[sex] = model
  return model
}

const outfit = (a) =>
  ['hair' + a.cut, 'top' + a.top, 'pants' + a.bottom, 'shoe' + a.shoe].filter(
    (k) => k !== 'hair4',
  )
export async function prepare(a, quality) {
  const [maps, model] = await Promise.all([
    surfaceSet(outfit(a), a.sex, quality),
    load(a.sex),
  ])
  const { parts, root, cache, pending, register } = model
  await Promise.all(
    outfit(a).map(async (k) => {
      if (parts[k]) {
        if (cache.delete(k)) cache.add(k)
        return
      }
      if (!pending.has(k)) {
        const file = (a.sex ? 'm-' : 'f-') + k + '.glb'
        pending.set(
          k,
          new GLTFLoader()
            .loadAsync(file)
            .then(({ scene }) => {
              const mesh = scene.getObjectByName(k)
              mesh.bind(parts.skin.skeleton, new T.Matrix4())
              root.add(mesh)
              register(mesh)
              cache.add(k)
            })
            .finally(() => pending.delete(k)),
        )
      }
      await pending.get(k)
    }),
  )
  return maps
}
function trimCache(model) {
  const { cache, parts, anim } = model
  for (let k of cache) {
    if (cache.size <= 7) break
    const o = parts[k]
    if (o.visible) continue
    o.removeFromParent()
    o.material.map?.dispose()
    o.geometry.dispose()
    o.material.dispose()
    if (anim.includes(o)) anim.splice(anim.indexOf(o), 1)
    delete parts[k]
    cache.delete(k)
  }
}
function morph(o, key, val) {
  let i = o.morphTargetDictionary?.[key]
  if (i !== undefined) o.morphTargetInfluences[i] = val
}
export function avatar(a, maps) {
  const { root, bones: b, parts: p, anim, height } = models[a.sex]
  const size = 0.95 + 0.00135 * a.height
  root.scale.setScalar((size * 1.86) / height)
  root.position.y = 0.024

  const selected = outfit(a)
  for (let k in p)
    if (/^(hair|top|pants|shoe)\d/.test(k)) p[k].visible = selected.includes(k)
  for (const other of models) if (other) detachSurfaces(other.parts)
  trimCache(models[a.sex])
  applySurfaces(p, maps)
  p.glass.visible = !!a.glasses
  for (let k of ['phones', 'earrings', 'hat', 'watch']) p[k].visible = !!a[k]
  p.skin.material.userData.facial.value = a.beard
  p.skin.material.userData.makeup.value = a.makeup
  p.skin.material.userData.tattoo.value = a.tattoo
  p.skin.material.userData.tone.value.set(hairs[a.hair])
  p.eyes.material.userData.iris.value.set(eyes[a.eye])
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

  if (a.cut !== 4)
    tint(
      p['hair' + a.cut],
      hairs[a.hair],
      [10, 12, 8, 7, 0, 39, 12, 1.3, 18, 21, 6, 14, 1.5, 9, 5, 14][a.cut],
    )
  tint(p.brows, hairs[a.hair > 4 ? 1 : a.hair], 1.7)
  tint(
    p['top' + a.top],
    colors[a.color],
    [2.05, 1.8, 15.6, 1.65, 7, 7, 1.55, 3.8, 4.2, 7][a.top],
  )
  tint(
    p['pants' + a.bottom],
    colors[a.trousers],
    [3, 4, 3, 1.4, 6, 10, 7, 10, 1.65, 5][a.bottom],
  )
  for (let o of anim)
    if (o.visible)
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

  p.bucket.visible = !!a.hat && !!a.hatStyle
  p.hat.visible = !!a.hat && !a.hatStyle
  const fitKey = [
    a.cut,
    a.hat,
    a.glasses,
    a.phones,
    a.face,
    a.top,
    a.bottom,
    a.shoe,
    a.weight,
    a.muscle,
    a.shoulders,
    a.waist,
    a.hips,
  ].join()
  const changed = fitKey !== models[a.sex].fitKey
  if (changed) {
    fitBody(p, a)
    models[a.sex].fitKey = fitKey
    models[a.sex].solve = hairSolver(p, b, a)
  }
  const necklaceKey = [
    a.chain,
    a.top,
    a.shoulders,
    a.weight,
    a.muscle,
    a.waist,
  ].join()
  if (p.chain && p.chain.name !== necklaceKey) {
    p.chain.removeFromParent()
    p.chain.traverse((o) => o.geometry?.dispose())
    delete p.chain
  }
  if (a.chain && !p.chain) {
    p.chain = necklace(b, p['top' + a.top], a.sex)
    p.chain.name = necklaceKey
  }
  const solve = models[a.sex].solve
  const expression = (models[a.sex].expression ??= {
    smile: 0.19,
    brow: 0.11,
    lid: 0,
  })
  function pose(t, dt = 0.016, turn = 0) {
    const look = p.eyes.material.userData.gaze.value
    const gazeTime = Math.floor(t * 0.64)
    const damp = 1 - Math.exp(-dt * 17)
    look.x +=
      (0.017 * sin(gazeTime * 7.32) +
        0.0028 * sin(t * 4.56) +
        0.0012 * sin(t * 12.7) -
        look.x) *
      damp
    look.y +=
      (0.011 * sin(gazeTime * 4.76) + 0.002 * sin(t * 5.08) - look.y) * damp
    const mood = a.mood || [1, 2, 1, 3, 2][Math.floor(t / 5) % 5]
    let shift = sin(t * 1.21),
      breath = sin(t * 2.15),
      sway = sin(t * 0.72)
    const cycle = t % 12.24
    let blink = 0
    for (const peak of [2.74, 6.11, 6.48, 10.36]) {
      const phase = (cycle - peak) / (cycle < peak ? 0.094 : 0.155)
      blink = Math.max(blink, 1 - T.MathUtils.smoothstep(Math.abs(phase), 0, 1))
    }
    const ease = 1 - Math.exp(-dt * 5.4)
    expression.smile +=
      ([0, 0.15, 0.78, -0.04][mood] +
        0.049 * shift +
        0.024 * sin(t * 3.1) -
        expression.smile) *
      ease
    expression.brow +=
      ([0, 0.084, 0.19, 0.59][mood] +
        0.04 * breath +
        0.03 * sin(t * 3.8) -
        expression.brow) *
      ease
    expression.lid +=
      ([0, -0.034, 0.015, -0.091][mood] +
        0.013 * sin(t * 1.77) -
        expression.lid) *
      ease
    blink += expression.lid * (1 - blink)
    for (let m of anim) {
      if (!m.visible) continue
      morph(m, 'blink', blink)
      morph(m, 'smile', expression.smile)
      morph(m, 'brow', expression.brow)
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
        -s *
          (0.477 +
            0.052 * a.sex -
            (a.hips - 50) * 0.00057 -
            (a.weight - 38) * 0.00034 +
            0.016 * breath +
            0.024 * s * shift),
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
    if (a.cut !== 4 && !a.phones) gesture(b, '_l', (t % 18) - 4, a.sex, true)
    gesture(b, '_r', (t % 18) - 12, a.sex, false)
    solve(dt, turn)
  }
  return { root, pose, size, feet: [b.foot_l, b.foot_r] }
}
