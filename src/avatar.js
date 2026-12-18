import { stepHair } from './hair-motion'
import { plantFeet } from './stance'
import { expressionAt } from './expression'
import { studioHead } from './studio'
import { locks, denim, corset } from './midnight'
import { illustration } from './illustration'
import { neutral, sculptor, studioContour } from './face'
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
  ...neutral,
  stylize: 0,
  portraitMode: 0,
  midnight: 0,
  fringe: 0,
  name: 'Алиса',
  sex: 0,
  skin: 1,
  eye: 0,
  splitEyes: 0,
  secondEye: 4,
  freckles: 0,
  roots: 25,
  lockLength: 55,
  lockVolume: 50,
  lockDensity: 60,
  ombre: 0,
  tips: 3,
  browMode: 0,
  browColor: 1,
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
      m.roughness = 0.46
      m.side = T.FrontSide
      m.userData.gaze = { value: new T.Vector2() }
      m.userData.secondEye = { value: new T.Color() }
      m.userData.studio = { value: 0 }
      m.userData.iris = { value: new T.Color() }
      m.onBeforeCompile = (shader) => {
        shader.uniforms.gaze = m.userData.gaze
        shader.uniforms.secondEye = m.userData.secondEye
        shader.vertexShader =
          'varying float eyeSide;\n' +
          shader.vertexShader.replace(
            '#include <begin_vertex>',
            '#include <begin_vertex>\n eyeSide=step(0.,position.x);',
          )
        shader.uniforms.studio = m.userData.studio
        shader.uniforms.iris = m.userData.iris
        shader.fragmentShader =
          'uniform float studio; uniform vec3 iris, secondEye; varying float eyeSide; uniform vec2 gaze;\n' +
          shader.fragmentShader.replace(
            '#include <map_fragment>',
            `
     vec4 raw=texture2D(map,vMapUv-gaze);
     vec2 q=vMapUv-gaze-(vMapUv.x>.5?vec2(.7078,.2792):vec2(.291,.6804));
     q*=1.-.14*studio;
     float radial=length(q);
     float angle=atan(q.y,q.x);
     float fibres=sin(49.*angle+1.6*sin(16.*angle)+radial*78.);
     float aa=clamp(fwidth(radial)*.65,.003,.035);
     fibres*=1.-smoothstep(.004,.016,aa);
     float lower=smoothstep(-.075,.095,q.y);
     vec3 irisTone=mix(iris,secondEye,eyeSide);
     vec3 eye=irisTone*(.42+1.48*lower)*(1.+.18*fibres);
     eye+=vec3(.084,.041,.013)*(1.-smoothstep(.002,.021,abs(radial-.069)))*(.8+.2*fibres);
     eye=mix(vec3(.006,.004,.008),eye,smoothstep(.047-aa,.049+aa,radial));
     eye*=1.-.79*smoothstep(.088,.109,radial);
     // Shade under the lid independently of the moving iris.
     float lidLight=smoothstep(-.072,.048,q.y+gaze.y);
     vec3 white=mix(vec3(.22,.17,.18),vec3(.66,.59,.56),lidLight);
     white*=1.-.26*smoothstep(.125,.22,abs(q.x+gaze.x));
     eye=mix(eye,white,smoothstep(.114-aa,.116+aa,radial));
     vec2 reflection=q+gaze*.65;
     eye+=vec3(2.1,2.2,2.3)*(1.-smoothstep(.006,.021+aa,length((reflection-vec2(-.04,-.05))*vec2(.78,1.28))));
     eye+=vec3(.72,.79,.9)*(1.-smoothstep(.002,.013+aa,length(reflection-vec2(.043,.046))));
     diffuseColor*=vec4(eye,raw.a);`,
          )
      }
    }
    if (k === 'lashes') {
      m.opacity = sex ? 0.63 : 0.84
      m.roughness = 1
      m.color.set('#251820')
      // Both eyelash atlases place the lower fringe below the UV midpoint.
      m.onBeforeCompile = (shader) => {
        shader.fragmentShader = shader.fragmentShader.replace(
          '#include <map_fragment>',
          `
          #include <map_fragment>
          float lowerFringe=smoothstep(.48,.57,vMapUv.y);
          diffuseColor.a*=mix(1.16,.38,lowerFringe);
          `,
        )
      }
    }
    if (k === 'lashes' || k === 'brows') {
      o.castShadow = false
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
        smile.setY(i, smile.getY(i) + 0.005 * cheek * (1 + 0.11 * Math.sign(x)))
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
      const locks = k.startsWith('hair')
      if (locks) {
        o.geometry.computeBoundingBox()
        const { min, max } = o.geometry.boundingBox
        m.userData.dye = { value: new T.Vector4() }
        m.userData.roots = { value: 0 }
        m.userData.hairRange = {
          value: new T.Vector2(min.y, 1 / Math.max(0.001, max.y - min.y)),
        }
      }
      let hair = k.startsWith('hair') || k === 'brows'
      m.onBeforeCompile = (shader) => {
        if (locks) {
          shader.uniforms.dye = m.userData.dye
          shader.uniforms.roots = m.userData.roots
          shader.uniforms.hairRange = m.userData.hairRange
          shader.vertexShader =
            'uniform vec2 hairRange; varying float heightInHair;\n' +
            shader.vertexShader.replace(
              '#include <begin_vertex>',
              '#include <begin_vertex>\n heightInHair=(position.y-hairRange.x)*hairRange.y;',
            )
          shader.fragmentShader =
            'uniform vec4 dye; uniform float roots; varying float heightInHair;\n' +
            shader.fragmentShader
        }
        shader.fragmentShader = shader.fragmentShader.replace(
          '#include <map_fragment>',
          `
    vec4 printColor=texture2D(map,vMapUv);
    float luma=dot(printColor.rgb,vec3(.30,.58,.12));
    float fiber=${hair ? '1.+.07*sin(vMapUv.x*1591.+5.*sin(vMapUv.y*31.)+sin(vMapUv.x*517.))*(1.-smoothstep(.0008,.003,fwidth(vMapUv.x)))' : '1.+.053*sin(vMapUv.x*1190.)*sin(vMapUv.y*1330.)*(1.-smoothstep(.001,.003,fwidth(vMapUv.x)))'};
    ${locks ? 'diffuseColor.rgb=mix(diffuseColor.rgb,dye.rgb,dye.a*(1.-smoothstep(.06,.52,heightInHair))); fiber*=1.-roots*.72*smoothstep(.48,1.,heightInHair+.055*sin(vMapUv.x*97.));' : ''}
    diffuseColor*=vec4(vec3(pow(luma,${hair ? '0.8' : '0.68'})*fiber),printColor.a);
    diffuseColor.rgb=diffuseColor.rgb/(1.+.32*max(0.,max(diffuseColor.r,max(diffuseColor.g,diffuseColor.b))-.45));`,
        )
      }
      m.customProgramCacheKey = () => (hair ? 'hair' : 'cloth')
    }
    surfaceShader(m, k)
    illustration(m, k)
    if (!sex && (k === 'top1' || k === 'shoe2')) corset(m, k === 'shoe2')
    if (!sex && k === 'pants2') denim(m)
  }
  root.traverse(register)
  for (const key of ['skin', 'eyes', 'brows', 'lashes'])
    parts[key].visible = true
  Object.assign(parts, details(bones, sex))
  let height = sex ? 1.8 : 1.67
  parts.phones = headset(bones.head, sex)
  const model = {
    pelvisY: bones.pelvis.position.y,
    legLength: -bones.calf_l.position.y - bones.foot_l.position.y,
    studio: sex ? null : await studioHead(root, parts.skin, bones),
    locks: sex ? null : locks(root, parts.skin, bones),
    sculpt: sculptor(parts, sex),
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
  const portrait = !a.sex && a.portraitMode === 1
  const art = a.stylize / 100
  const silhouette = a.sex ? 0 : art
  const style = portrait ? art : 0
  const leg = 1 + 0.095 * silhouette + 0.095 * style
  const lift = models[a.sex].legLength * (leg - 1)
  b.pelvis.position.y = models[a.sex].pelvisY + lift
  for (const side of ['_l', '_r']) {
    b['thigh' + side].scale.y = leg
    b['foot' + side].scale.y = 1 / leg
  }
  const factor = (size * 1.86) / (height + lift)
  root.scale.set(
    factor * (1 - 0.055 * silhouette - 0.034 * style),
    factor,
    factor,
  )
  b.head.scale.set(
    1 + 0.055 * silhouette,
    1 + 0.025 * silhouette - 0.027 * style,
    1,
  )
  for (const part of Object.values(p)) {
    const uniform = part.material?.userData?.illustration
    if (uniform) uniform.value = portrait && part === p.skin ? art * 0.45 : art
  }
  root.position.y = 0.024

  const selected = outfit(a)
  for (let k in p)
    if (/^(hair|top|pants|shoe)\d/.test(k)) p[k].visible = selected.includes(k)
  for (const other of models) if (other) detachSurfaces(other.parts)
  trimCache(models[a.sex])
  applySurfaces(p, maps)
  if (!a.sex) {
    const strands = models[0].studio.strands
    strands.visible = !!(
      portrait &&
      a.fringe &&
      a.cut === 1 &&
      !a.hat &&
      !a.phones
    )
    if (strands.visible) p.hair1.visible = false
    tint(strands, hairs[a.hair], 1.0)
    const mat = strands.material
    mat.userData.scalp.value.set(tones[a.skin])
    mat.userData.shape.value.set(
      a.lockLength / 100,
      a.lockVolume / 100,
      a.lockDensity / 100,
      a.roots / 100,
    )
    mat.userData.dye.value.set(
      ...new T.Color(hairs[a.tips]).toArray(),
      a.ombre / 100,
    )
    if (!strands.visible) models[0].studio.motion = {}
    const front = models[0].locks
    front.visible =
      !portrait && !!a.fringe && a.cut === 1 && !a.hat && !a.phones
    tint(front, hairs[a.hair], 1.3)
    p.skin.material.userData.midnight.value = a.midnight
    // The depth pass otherwise casts a full T-shirt shadow over bare shoulders.
    p.top1.castShadow = !a.midnight
    p.top1.material.userData.corset.value = a.midnight
    p.shoe2.material.userData.corset.value = a.midnight
    p.pants2.material.userData.denim.value = a.midnight
  }
  p.glass.visible = !!a.glasses
  for (let k of ['phones', 'earrings', 'hat', 'watch']) p[k].visible = !!a[k]
  p.skin.material.userData.facial.value = a.beard
  p.skin.material.userData.makeup.value = a.makeup
  p.skin.material.userData.tattoo.value = a.tattoo
  p.skin.material.userData.tone.value.set(hairs[a.hair])
  p.skin.material.userData.freckles.value = a.freckles / 100
  p.eyes.material.userData.studio.value = Number(portrait)
  p.eyes.material.userData.secondEye.value.set(
    eyes[a.splitEyes ? a.secondEye : a.eye],
  )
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
  if (a.cut !== 4) {
    const hair = p['hair' + a.cut].material.userData
    hair.roots.value = a.roots / 100
    hair.dye.value.set(
      ...new T.Color(hairs[a.tips]).multiplyScalar(12).toArray(),
      a.cut === 1 && portrait ? a.ombre / 100 : 0,
    )
  }
  tint(p.brows, hairs[a.browMode ? a.browColor : a.hair > 4 ? 1 : a.hair], 1.7)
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
        face: (a.face - 50) * 0.008 - 0.16 * (portrait ? 0 : silhouette),
        eyeSize:
          (a.eyeSize - 50) * 0.009 +
          (portrait
            ? 0.342 + 0.105 * style
            : art * (0.58 - 0.003 * (a.eyeSize - 50))),
        nose:
          (a.nose - 50) * 0.011 -
          (portrait
            ? 0.254 + 0.146 * style
            : art * (0.32 + 0.003 * (a.nose - 50))),
        lips: (a.lips - 50) * 0.008 + (portrait ? 0.245 - 0.152 * style : 0),
        chin: (a.chin - 50) * 0.012,
        weight: (a.weight - 38) * 0.0053,
        muscle: (a.muscle - 28) * 0.009,
      }))
        morph(o, k, v)

  p.bucket.visible = !!a.hat && !!a.hatStyle
  p.hat.visible = !!a.hat && !a.hatStyle
  const fitKey = [
    style,
    a.midnight,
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
    fitBody(p, a, style)
    models[a.sex].fitKey = fitKey
    models[a.sex].solve = hairSolver(p, b, a)
  }
  // Shape the lower face without overwriting the player's sliders.
  const contour = { ...a }
  for (const [key, target] of Object.entries({
    eyelid: 72,
    underEye: 64,
    noseSlope: 14,
    jawWidth: 0,
    chinWidth: 0,
    chinLength: 66,
    lowerCheek: 10,
    tip: 15,
    bridge: 20,
    outerEye: 80,
    eyeWidth: 85,
    mouthWidth: 28,
  })) {
    contour[key] +=
      (target - a[key]) * (portrait ? 0 : art) * (a.sex ? 0.38 : 0.9)
  }
  // Offset the studio rest shape while retaining the full slider range.
  if (portrait) studioContour(contour, style)
  models[a.sex].sculpt(
    contour,
    changed,
    portrait ? models[0].studio.delta : null,
  )
  const necklaceKey = [
    style,
    a.midnight,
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
    p.chain = necklace(
      b,
      a.midnight ? p.skin : p['top' + a.top],
      a.sex,
      a.midnight,
    )
    p.chain.name = necklaceKey
  }
  const solve = models[a.sex].solve
  const expression = (models[a.sex].expression ??= {
    smile: 0.19,
    brow: 0.11,
    lid: 0,
    yaw: 0,
  })
  function pose(t, dt = 0.016, turn = 0) {
    const look = p.eyes.material.userData.gaze.value
    const blink = expressionAt(expression, look, t, dt, a.mood, portrait, turn)
    let shift = sin(t * 1.21),
      breath = sin(t * 2.15),
      sway = sin(t * 0.72)
    for (let m of anim) {
      if (!m.visible) continue
      morph(m, 'blink', blink)
      morph(m, 'smile', expression.smile)
      morph(m, 'brow', expression.brow)
    }
    // Shift the hips over the planted feet, with a counter-rotation at the spine.
    let lean =
      (portrait ? 0.011 : 0.017) * sin(t * 0.71) + (portrait ? 0.054 : 0.011)
    b.pelvis.position.x = lean
    b.pelvis.rotation.set(
      0,
      0.034 * shift + (portrait ? 0.1 : 0),
      0.022 * shift + (portrait ? 0.085 : 0),
    )
    b.spine_01.rotation.z = -lean * 1.46 - 0.02 * shift - (portrait ? 0.105 : 0)
    b.spine_02.rotation.set(
      0.008 * breath,
      0.043 * sway - (portrait ? 0.17 : 0),
      0.021 * shift + (portrait ? 0.035 : 0),
    )
    b.spine_03.rotation.x = 0.014 * breath
    b.neck_01.rotation.y = 0.035 * shift
    b.head.rotation.set(
      0.012 + 0.031 * shift,
      -0.065 * sway + expression.yaw,
      0.028 * sin(t * 1.8) + 0.055 * expression.smile,
    )
    for (let s of [-1, 1]) {
      const side = s > 0 ? '_l' : '_r'
      const collar = b['clavicle' + side]
      collar.rotation.set(
        0,
        portrait ? -s * 0.06 : 0,
        portrait ? -s * (0.075 + 0.014 * breath) - 0.028 : 0,
      )
      b['upperarm' + side].rotation.set(
        0.3 + shift * 0.057 + s * (portrait ? 0.155 : 0.046),
        0.01,
        -s *
          (0.477 -
            (portrait ? 0.112 : 0) +
            0.052 * a.sex -
            (a.hips - 50) * 0.00057 -
            (a.weight - 38) * 0.00034 +
            0.016 * breath +
            0.024 * s * shift),
      )
      b['lowerarm' + side].rotation.set(
        0.114 + 0.035 * breath + (portrait && s < 0 ? 0.125 : 0),
        s * 0.095,
        -s * 0.025,
      )
      b['hand' + side].rotation.set(
        portrait ? 0.105 + 0.025 * sway : 0.326,
        -s * (portrait ? 0.25 : 0.14),
        -s * 0.05,
      )
      const fingers = ['index', 'middle', 'ring', 'pinky']
      for (const [j, finger] of fingers.entries()) {
        for (let i = 1; i <= 3; i++) {
          const joint = b[finger + '_0' + i + side]
          const curl = [0.085, 0.19, 0.115][i - 1] + 0.033 * j + 0.022 * breath
          joint.rotation.set(
            0,
            portrait && i === 1 ? s * (1.5 - j) * 0.033 : 0,
            -s * (portrait ? curl : 0.199 + i * 0.03 + 0.048 * breath),
          )
        }
      }
      b['thumb_01' + side].rotation.y = portrait ? s * 0.145 : 0
      if (portrait) continue
      b['thigh' + side].rotation.y = -0.027 * shift + s * 0.04
      b['thigh' + side].rotation.z =
        -s * (a.sex ? 0.033 : 0.057) - lean / 0.84 - b.pelvis.rotation.z
      b['thigh' + side].rotation.x = 0
      b['calf' + side].rotation.x = 0
      b['foot' + side].rotation.set(0, 0, lean / 0.84)
    }
    if (portrait) plantFeet(b, 0.0003 * Math.max(0, a.weight - 38))
    if (a.cut !== 4 && !a.phones) gesture(b, '_l', (t % 18) - 4, a.sex, true)
    const cycle = t % 18
    if (portrait && a.midnight && (cycle < 4 || cycle > 16)) {
      // Hold across the loop boundary and release before brushing the hair.
      const phase = cycle > 16 ? cycle - 16 : cycle + 2
      gesture(b, '_r', phase, a.sex, false, a)
    } else gesture(b, '_r', cycle - 12, a.sex, false)
    if (portrait && models[0].studio.strands.visible) {
      const studio = models[0].studio
      const offsets = stepHair(
        (studio.motion ??= {}),
        turn + b.head.rotation.y,
        dt,
        a.lockLength / 100,
      )
      studio.strands.material.userData.sway.value.fromArray(offsets)
    }
    solve(dt, turn)
  }
  return { root, pose, size, feet: [b.foot_l, b.foot_r] }
}
