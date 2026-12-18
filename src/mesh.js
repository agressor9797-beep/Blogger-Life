import * as T from 'three'

import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js'
export { T }
export const pi = Math.PI,
  sin = Math.sin,
  cos = Math.cos,
  V = (...a) => new T.Vector3(...a),
  mix = (a, b, t) => a + (b - a) * t,
  clamp = (n, a, b) => Math.max(a, Math.min(n, b))
export function put(p, o, x = 0, y = 0, z = 0) {
  p.add(o)
  o.position.set(x, y, z)
  return o
}
export function group(p, ...xyz) {
  return put(p, new T.Group(), ...xyz)
}
export function tex(w, h, draw) {
  let c = document.createElement('canvas')
  c.width = w
  c.height = h
  draw(c.getContext('2d'), w, h)
  let t = new T.CanvasTexture(c)
  t.colorSpace = T.SRGBColorSpace
  return t
}
const mats = new Map()
export function mat(c) {
  if (c.isMaterial) return c
  if (!mats.has(c))
    mats.set(c, new T.MeshStandardMaterial({ color: c, roughness: 0.74 }))
  return mats.get(c)
}
export function flat(c) {
  return new T.MeshBasicMaterial(c.isTexture ? { map: c } : { color: c })
}
export function paint(p, g, c, ...xyz) {
  let m = put(p, new T.Mesh(g, mat(c)), ...xyz)
  m.castShadow = !m.material.transparent && !m.material.isMeshBasicMaterial
  m.receiveShadow = true
  return m
}
export function line(p, c, r, pts, n = 12, sides = 7) {
  return paint(
    p,
    new T.TubeGeometry(
      new T.CatmullRomCurve3(pts.map((a) => V(...a))),
      n,
      r,
      sides,
      false,
    ),
    c,
  )
}
export function ring(p, c, x, y, z, r, t) {
  return paint(p, new T.TorusGeometry(r, t, 8, 48), c, x, y, z)
}
// Cross sections go from bottom to top. Positive z faces the viewer.
export function loft(p, c, rows, n = 28, form) {
  let pos = [],
    uv = [],
    idx = [],
    last = rows.length - 1
  rows.forEach(([y, w, d, z = 0, x = 0], j) => {
    for (let i = 0; i <= n; i++) {
      let a = (i / n - 0.5) * 2 * pi,
        v = [x + w * sin(a), y, z + d * cos(a)]
      pos.push(...(form ? form(v, a, j) : v))
      uv.push(i / n, j / last)
      let k = j * (n + 1) + i
      if (i < n && j < last)
        idx.push(k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1)
    }
  })
  let g = new T.BufferGeometry()
  g.setAttribute('position', new T.Float32BufferAttribute(pos, 3))
  g.setAttribute('uv', new T.Float32BufferAttribute(uv, 2))
  g.setIndex(idx)
  g.computeVertexNormals()
  let a = g.attributes.normal
  for (let j = 0; j <= last; j++) {
    let k = j * (n + 1),
      v = V()
        .fromBufferAttribute(a, k)
        .add(V().fromBufferAttribute(a, k + n))
        .normalize()
    for (let l of [k, k + n]) a.setXYZ(l, v.x, v.y, v.z)
  }
  return paint(p, g, c)
}
// Bake fixed details into one draw call per material in the local coordinate system.
export function batch(root) {
  root.updateWorldMatrix(true, true)
  let inv = root.matrixWorld.clone().invert(),
    sets = new Map()
  root.traverse((m) => {
    if (!m.isMesh || m.isSkinnedMesh || m.material.transparent) return
    let c = m.material
    if (!sets.has(c)) sets.set(c, [])
    sets.get(c).push(m)
  })
  for (let [c, ms] of sets) {
    if (ms.length < 2) continue
    let gs = ms.map((m) => {
      let g = m.geometry.index ? m.geometry.toNonIndexed() : m.geometry
      if (!g.attributes.uv)
        g.setAttribute(
          'uv',
          new T.Float32BufferAttribute(
            new Float32Array(g.attributes.position.count * 2),
            2,
          ),
        )
      g.applyMatrix4(new T.Matrix4().multiplyMatrices(inv, m.matrixWorld))
      m.removeFromParent()
      m.geometry.dispose()
      return g
    })
    paint(root, mergeGeometries(gs), c)
  }
}
export function shadow(p, x, y, z, w, d, opacity = 0.4) {
  const t = (shadow.map ??= tex(128, 128, (c) => {
    let g = c.createRadialGradient(64, 64, 1, 64, 64, 64)
    g.addColorStop(0, '#fff')
    g.addColorStop(0.55, 'rgba(255,255,255,.4)')
    g.addColorStop(1, 'rgba(255,255,255,0)')
    c.fillStyle = g
    c.fillRect(0, 0, 128, 128)
  }))
  let m = paint(
    p,
    new T.PlaneGeometry(w, d),
    new T.MeshBasicMaterial({
      map: t,
      color: 0x160f22,
      transparent: true,
      opacity,
      depthWrite: false,
    }),
    x,
    y,
    z,
  )
  m.rotation.x = -pi / 2
  return m
}
