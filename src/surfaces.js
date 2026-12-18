import { T } from './mesh'

// Store normal X/Y and roughness in one linear texture. It costs a single
// sample at runtime. The albedo remains sRGB, including optional shoe detail.
const loader = new T.TextureLoader()
const cache = new Map()
const pending = new Map()
export const profiles = {
  low: { label: 'Экономия', pixels: 650000, shadow: 512, limit: 30, detail: 0 },
  medium: {
    label: 'Баланс',
    pixels: 1250000,
    shadow: 1024,
    limit: 30,
    detail: 1,
  },
  high: {
    label: 'Высокое',
    pixels: 2600000,
    shadow: 1536,
    limit: 60,
    detail: 2,
  },
}
async function texture(key, color) {
  if (cache.has(key)) {
    const tex = cache.get(key)
    cache.delete(key)
    cache.set(key, tex)
    return tex
  }
  if (!pending.has(key)) {
    pending.set(
      key,
      loader
        .loadAsync(key + '.webp')
        .then((tex) => {
          tex.flipY = false
          tex.wrapS = tex.wrapT = T.RepeatWrapping
          if (color) tex.colorSpace = T.SRGBColorSpace
          tex.anisotropy = 2
          cache.set(key, tex)
          return tex
        })
        .finally(() => pending.delete(key)),
    )
  }
  return pending.get(key)
}

export async function surfaceSet(keys, sex, quality) {
  const detail = profiles[quality].detail
  const result = {}
  await Promise.all(
    ['skin', ...keys].map(async (k) => {
      const name =
        (['skin', 'pants1', 'shoe1'].includes(k) ? (sex ? 'm-' : 'f-') : '') + k
      const [normal, hd] = await Promise.all([
        detail > 0 ? texture(name + '-pbr', false) : null,
        detail === 2 &&
        (k.startsWith('shoe') || ['hair15', 'hair8', 'hair1'].includes(k))
          ? texture(name + '-hd', true)
          : null,
      ])
      result[k] = { normal, hd }
    }),
  )
  return result
}
export function applySurfaces(parts, set) {
  const active = new Set()
  for (const [k, { normal, hd }] of Object.entries(set)) {
    const m = parts[k].material
    const wasMapped = !!m.normalMap
    m.normalMap = normal
    m.userData.originalMap ??= m.map
    m.map = hd || m.userData.originalMap
    if (wasMapped !== !!normal) m.needsUpdate = true
    active.add(normal)
    active.add(hd)
  }
  // Detach old maps even on hidden parts, otherwise they keep decoded images alive.
  for (const [key, tex] of cache) {
    if (cache.size <= Math.max(3, active.size + 1)) break
    if (active.has(tex)) continue
    cache.delete(key)
    tex.dispose()
  }
}
export function detachSurfaces(parts) {
  for (const o of Object.values(parts)) {
    const m = o.material
    if (!m?.userData.originalMap) continue
    if (m.normalMap) m.needsUpdate = true
    m.normalMap = null
    m.map = m.userData.originalMap
  }
}
export function surfaceShader(m, k) {
  const kind = k.replace(/[0-9]/g, '')
  if (!['top', 'pants', 'hair', 'skin', 'shoe'].includes(kind)) return
  const previous = m.onBeforeCompile
  const baseKey = m.customProgramCacheKey()
  const scale = { skin: 0.29, top: 0.89, pants: 0.72, hair: 0.34, shoe: 0.82 }[
    kind
  ]
  m.normalScale.set(scale, scale)
  m.roughness = { skin: 0.57, top: 0.84, pants: 0.82, hair: 0.67, shoe: 0.55 }[
    kind
  ]
  m.customProgramCacheKey = () => baseKey + '-surface-' + kind
  m.onBeforeCompile = function (shader, renderer) {
    previous.call(this, shader, renderer)
    shader.fragmentShader = shader.fragmentShader
      .replace(
        '#include <roughnessmap_fragment>',
        `
 float roughnessFactor=roughness;
 #ifdef USE_NORMALMAP
  vec3 surface=texture2D(normalMap,vNormalMapUv).rgb;
  roughnessFactor=clamp(surface.b,.35,.97);
  diffuseColor.rgb*=1.+(surface.r-surface.g)*.19;
 #endif
 `,
      )
      .replace(
        '#include <normal_fragment_maps>',
        `
 #ifdef USE_NORMALMAP_TANGENTSPACE
   vec2 xy=(surface.rg*2.-1.)*normalScale;
   normal=normalize(tbn*vec3(xy,sqrt(max(.02,1.-dot(xy,xy)))));
 #endif
 `,
      )
    if (kind === 'hair') {
      // Broad, strand-aligned secondary reflection. Attenuate the isotropic lobe.
      shader.fragmentShader = shader.fragmentShader.replace(
        '#include <lights_fragment_end>',
        `
 #include <lights_fragment_end>
 reflectedLight.directSpecular*=.19;
 #ifdef USE_NORMALMAP_TANGENTSPACE
 vec3 halfVector=normalize(vec3(-.32,.56,1.67));
 float glint=pow(max(.0,1.-pow(abs(dot(tbn[1],halfVector)),2.)),26.);
 float band=glint*max(.0,dot(normal,halfVector));
 reflectedLight.directSpecular+=sqrt(diffuseColor.rgb)*.078*band*(.68+surface.r);
 #endif
 `,
      )
    }
    if (kind === 'skin') {
      shader.fragmentShader = shader.fragmentShader.replace(
        '#include <lights_fragment_end>',
        `
 #include <lights_fragment_end>
 float edge=pow(1.-clamp(normal.z,0.,1.),2.);
 reflectedLight.indirectDiffuse+=diffuseColor.rgb*vec3(.115,.043,.028)*edge;
 float gloss=faceZone*(.28*noseTip+.63*lowerLip);
 reflectedLight.directSpecular*=.52+gloss;
 reflectedLight.indirectDiffuse+=diffuseColor.rgb*faceZone*vec3(.052,.026,.025)*(1.-max(0.,normal.z));
 `,
      )
    }
    if (kind === 'top') {
      shader.vertexShader =
        'attribute vec3 tailoring;varying vec3 stitch;\n' +
        shader.vertexShader.replace(
          '#include <begin_vertex>',
          '#include <begin_vertex>\n stitch=tailoring;',
        )
      shader.fragmentShader =
        'varying vec3 stitch;\n' +
        shader.fragmentShader
          .replace(
            '#include <roughnessmap_pars_fragment>',
            `
 #include <roughnessmap_pars_fragment>
 float seam(float d){
 float aa=max(.0004,fwidth(d)*.7);
 return 1.-smoothstep(.00045,.00075+aa,abs(d));
 }`,
          )
          .replace(
            '#include <color_fragment>',
            `
 #include <color_fragment>
 float cuff=1.-smoothstep(-.001,.001,stitch.x);
 float seamLine=seam(stitch.x);
 float thread=seam(stitch.x-.0035)*smoothstep(-.35,.2,sin(stitch.y*940.));
 float rib=sin(stitch.y*1530.)*(1.-smoothstep(.001,.0035,fwidth(stitch.y)));
 diffuseColor.rgb*=1.-.24*seamLine+.18*thread+cuff*(.085*rib-.095)-.12*seam(stitch.z);
 `,
          )
    }
  }
}
