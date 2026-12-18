import { T, V, clamp } from './mesh'
const smooth = T.MathUtils.smoothstep
const rest = (o) =>
  (o.userData.rest ??= o.geometry.attributes.position.array.slice())
export function fitBody(p, a) {
  const h = a.sex ? 1.76 : 1.61,
    top = p['top' + a.top],
    pants = p['pants' + a.bottom]
  const short = a.top === 1 || a.top === 3
  for (const o of [p.skin, top, pants]) {
    const pos = o.geometry.attributes.position,
      src = rest(o)
    for (let i = 0; i < pos.count; i++) {
      let x = src[3 * i],
        y = src[3 * i + 1],
        z = src[3 * i + 2],
        u = y / h,
        r = Math.abs(x) / h
      const torso = 1 - smooth(r, 0.125, 0.18)
      const shoulders =
        (a.shoulders - 50) *
        0.0022 *
        smooth(u, 0.66, 0.79) *
        (1 - smooth(u, 0.8, 0.86))
      const waist =
        (a.waist - 50) * 0.003 * (1 - smooth(Math.abs(u - 0.617), 0.01, 0.094))
      const hips =
        (a.hips - 50) * 0.0023 * (1 - smooth(Math.abs(u - 0.49), 0.028, 0.138))
      x *= 1 + torso * (shoulders + waist + hips)
      z *= 1 + torso * (waist * 0.64 + hips * 0.7)
      if (o === p.skin && a.top === 8 && z > 0)
        z -=
          0.016 *
          torso *
          (1 - smooth(Math.abs(u - 0.785), 0.016, 0.046)) *
          smooth(z, 0.01, 0.095)
      if (o === top) {
        if ([6, 7, 8].includes(a.top) && z > 0)
          z +=
            0.012 *
            torso *
            (1 - smooth(Math.abs(u - 0.785), 0.02, 0.08)) *
            smooth(z, 0.01, 0.095)
        // Clear the waistband, pocket seams and top of the shorts.
        const hem = torso * (1 - smooth(u, 0.515, 0.605))
        x *= 1 + hem * (a.bottom === 0 ? 0.065 : 0.012)
        z +=
          (z > 0.018 ? 1 : -1) *
          hem *
          (a.top === 1 || a.top === 5 ? 0.04 : 0.02)
        if (a.top === 1 || a.top === 5) y -= hem * 0.048
      }
      if (o === pants) {
        const tuck = smooth(u, 0.46, 0.54)
        x *= 1 - 0.063 * tuck
        z = 0.019 + (z - 0.019) * (1 - 0.105 * tuck)
        // Narrow hems tuck into high shoes. Wide cuffs cover the shaft.
        const boot = [1, 7].includes(a.shoe)
        const cuff = 1 - smooth(u, 0.048, 0.12)
        const width = boot && [1, 3, 7, 8].includes(a.bottom) ? -0.24 : 0.12
        x += (x - Math.sign(x) * h * 0.101) * width * cuff
        z += (z - 0.033) * width * cuff
        if (a.bottom !== 2 && a.bottom !== 3)
          y += Math.max(0, 0.045 * h - y) * 0.9
      }
      pos.setXYZ(i, x, y, z)
    }
    pos.needsUpdate = true
  }
  const skin = p.skin,
    geo = skin.geometry,
    verts = rest(skin),
    idx = skin.userData.original
  let count = 0
  for (let i = 0; i < idx.length; i += 3) {
    let j = idx[i] * 3,
      y = verts[j + 1] / h,
      x = Math.abs(verts[j]) / h
    if (
      y < 0.53 &&
      y > (a.bottom === 2 ? 0.444 : a.bottom === 3 ? 0.09 : 0.061) &&
      x < 0.157
    )
      continue
    if (
      y > 0.467 &&
      y < (a.top === 2 ? 0.799 : 0.814) &&
      x > 0.068 &&
      !short &&
      x < 0.243
    )
      continue
    if (short && y > 0.73 && y < 0.797 && x < 0.132) continue
    if (
      y > 0.7 &&
      y < ([6, 7].includes(a.top) ? 0.804 : 0.782) &&
      x < 0.093 &&
      a.top !== 2
    )
      continue
    if (y < [0.029, 0.064, 0.035, 0.071, 0.074, 0.096, 0.096, 0.064][a.shoe])
      continue
    geo.index.array[count++] = idx[i]
    geo.index.array[count++] = idx[i + 1]
    geo.index.array[count++] = idx[i + 2]
  }
  geo.setDrawRange(0, count)
  geo.index.needsUpdate = true
  p.watch.scale.setScalar(
    (a.sex ? 1.14 : 1) *
      (short ? 0.82 : a.top === 8 ? 0.97 : 1.08) *
      (1 + (a.weight - 38) * 0.0018),
  )
  const scale = (a.sex ? 1.08 : 1) * (1 + (a.face - 50) * 0.0012)
  p.hat.scale.setScalar(scale)
  p.bucket.scale.setScalar(scale)
  p.earrings.scale.x = 1 + (a.face - 50) * 0.0012
  p.phones.scale.set(1.035 + (a.face - 50) * 0.001, 1.01, 1)
  const hair = p['hair' + a.cut]
  if (!hair) return
  const pos = hair.geometry.attributes.position,
    src = rest(hair),
    hy = a.sex ? 1.601 : 1.469,
    hz = a.sex ? 0.047 : 0.041
  for (let i = 0; i < pos.count; i++) {
    let x = src[i * 3],
      y = src[i * 3 + 1] - hy,
      z = src[i * 3 + 2] - hz
    if (a.hat) {
      const t = smooth(y, 0.012, 0.063)
      const fit = Math.min(
        1,
        1 / Math.hypot(x / (0.091 * scale), z / (0.114 * scale)),
      )
      const w = 1 + t * (fit - 1)
      x *= w
      z *= w
      y -= Math.max(0, y - 0.093) * 0.54
    }
    if (a.phones) {
      const pad = 1 - smooth(Math.hypot(y, z), 0.045, 0.078)
      x *= 1 - 0.22 * pad
      y -= Math.max(0, y - 0.138) * 0.53
    }
    if ([6, 13].includes(a.cut) && z > 0.052)
      y +=
        0.034 *
        (1 - smooth(Math.abs(x), 0.025, 0.075)) *
        smooth(z, 0.052, 0.1) *
        (1 - smooth(y, 0.041, 0.088))
    if (
      (a.glasses || [6, 13].includes(a.cut)) &&
      z > 0.068 &&
      y > 0.002 &&
      y < 0.07
    ) {
      const lens =
        (1 - smooth(Math.abs(x), 0.074, 0.095)) * smooth(z, 0.068, 0.098)
      y += Math.max(0, 0.053 - y) * lens
    }
    pos.setXYZ(i, x, y + hy, z + hz)
  }
  pos.needsUpdate = true
}

// Discrete damped guide chain. Collision surface is sampled once per outfit,
// in spine space, from the morphed back and the garment (including the hood).
export function hairSolver(p, b, a) {
  if (![1, 3, 8, 13, 14].includes(a.cut)) return () => {}
  const hair = p['hair' + a.cut],
    pos = hair.geometry.attributes.position,
    src = pos.array.slice()
  const hy = a.sex ? 1.601 : 1.469
  const v = V(),
    band = 0.018,
    back = new Float32Array(48).fill(0.018)
  for (let mesh of [p.skin, p['top' + a.top]]) {
    for (let i = 0; i < mesh.geometry.attributes.position.count; i++) {
      T.Mesh.prototype.getVertexPosition.call(mesh, i, v)
      if (Math.abs(v.x) > 0.19 || v.z > 0.05) continue
      let row = Math.floor((hy - v.y) / band)
      for (let j = Math.max(row - 2, 0); j <= Math.min(row + 2, 47); j++)
        back[j] = Math.min(back[j], v.z + 0.005 * Math.abs(row - j))
    }
  }
  const ids = []
  for (let i = 0; i < pos.count; i++)
    if (src[3 * i + 1] < hy - 0.033) ids.push(i)
  const bones = p.skin.skeleton,
    inv = (bone) => bones.boneInverses[bones.bones.indexOf(bone)]
  const headInverse = inv(b.head),
    spineBind = inv(b.spine_03).clone().invert()
  const relative = new T.Matrix4(),
    reverse = new T.Matrix4()
  const x = new Float32Array(11),
    velocity = x.slice()
  let last,
    previous = 0
  pos.setUsage(T.DynamicDrawUsage)
  return (dt, turn) => {
    let delta = clamp(turn - (last ?? turn), -0.6, 0.6)
    last = turn
    let impulse = clamp((delta - previous) * 2, -0.8, 0.8)
    previous = delta
    const steps = Math.max(1, Math.ceil(dt * 90)),
      step = dt / steps
    for (let j = 1; j <= 10; j++) velocity[j] += impulse * j * 0.12
    for (let i = 0; i < steps; i++)
      for (let j = 1; j <= 10; j++) {
        velocity[j] +=
          ((x[j - 1] - x[j]) * 180 - velocity[j] * 13 - x[j] * 12) * step
        x[j] = clamp(x[j] + velocity[j] * step, -0.075, 0.075)
      }
    b.head.updateWorldMatrix(true, false)
    relative
      .copy(spineBind)
      .multiply(reverse.copy(b.spine_03.matrixWorld).invert())
      .multiply(b.head.matrixWorld)
      .multiply(headInverse)
    reverse.copy(relative).invert()
    for (let i of ids) {
      v.fromArray(src, 3 * i)
      const length = hy - v.y,
        t = clamp(length * 17, 0, 9.999),
        k = Math.floor(t)
      const free = smooth(length, 0.033, 0.145)
      const behind = v.z < 0.02
      v.applyMatrix4(relative)
      v.x += free * (x[k] + (x[k + 1] - x[k]) * (t - k))
      if (behind) {
        const layer = clamp((hy - v.y) / band, 0, 46.999),
          row = Math.floor(layer)
        const clearance =
          back[row] + (back[row + 1] - back[row]) * (layer - row) - 0.016
        // Smooth projection keeps the layers of the locks in their original order.
        v.z -= free * Math.max(0, v.z - clearance) * 0.94
      } else if (v.y < hy - 0.095) {
        v.z += free * Math.max(0, 0.113 - v.z) * smooth(hy - v.y, 0.095, 0.165)
      }
      v.applyMatrix4(reverse)
      pos.setXYZ(i, v.x, v.y, v.z)
    }
    pos.needsUpdate = true
  }
}
