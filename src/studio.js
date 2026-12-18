import { hairlineGuides, crownGuides, flyawayGuides } from './hairline'
import { cardMaterial } from './cards'
import { T, V } from './mesh'

// The export stores Blender control points in tenths of a millimetre.
// Build narrow strips instead of rendering bevelled curves on mobile.
export async function studioHead(root, skin, bones) {
  const response = await fetch('studio.json')
  if (!response.ok) throw Error('Studio ' + response.status)
  const { curves, delta } = await response.json()
  const head = skin.skeleton.bones.indexOf(bones.head)
  const spine = skin.skeleton.bones.indexOf(bones.spine_03)
  const positions = [],
    indices = [],
    weights = [],
    joints = [],
    uv = [],
    cardNormals = [],
    directions = [],
    strandInfo = [],
    tones = []
  const crown = crownGuides()
  const flyaways = flyawayGuides()
  const layers = curves.concat(crown, hairlineGuides(), flyaways)
  for (const [id, row] of layers.entries()) {
    const loose = id >= layers.length - flyaways.length
    const fine = id >= curves.length + crown.length
    // A card covers several neighbouring guides.
    if (id < curves.length && id % 2 !== 0) continue
    const pts = [],
      radius = []
    for (let i = 1; i < row.length; i += 4) {
      pts.push(V(row[i], row[i + 1], row[i + 2]).multiplyScalar(0.0001))
      radius.push(row[i + 3] / 100)
    }
    const long = pts.length === 9 && pts[8].y < 1.3
    const sign = Math.sign(pts[2].x)
    const variation = Math.sin(id * 37.42)
    if (long) {
      // Fit the guide to the clavicle before deriving tangents.
      for (let k = 0; k < pts.length; k++) {
        const point = pts[k]
        const fall = T.MathUtils.smoothstep(k, 4, 8)
        point.x +=
          sign *
          (0.012 * variation * fall + 0.008 * Math.sin(k * 1.6 + id) * fall)
        // Guide the ends over the fabric instead of the upper arm.
        point.x -= sign * 0.055 * fall
        point.z += fall * 0.018
        point.y -= fall * (0.102 + 0.036 * variation)
      }
      // Layer the front locks at different lengths and offsets.
      const sweep = sign > 0 ? 0.004 : 0.003
      for (let j = 1; j <= 4; j++) {
        const arc = Math.sin((j * Math.PI) / 5)
        pts[j].x -= sign * sweep * arc * (0.65 + variation * 0.6)
        pts[j].z += arc * (0.008 + variation * 0.004)
      }
      if (id % 10 === 0) {
        pts[3].x -= sign * 0.008
        pts[4].x -= sign * 0.009
        for (let k = 0; k < radius.length; k++) radius[k] *= 0.27
      }
      pts[5].z += 0.023
      pts[6].z += 0.031
      pts[7].z += 0.018
    }
    // Offset the part and lift the roots in an arch.
    for (const point of pts) {
      const front = T.MathUtils.smoothstep(point.z, 0.04, 0.12)
      const part = front * T.MathUtils.smoothstep(point.y, 1.52, 1.603)
      const arch = Math.sin(Math.PI * Math.min(1, Math.abs(point.x) / 0.09))
      const atRoot = 1 - T.MathUtils.smoothstep(Math.abs(point.x), 0, 0.035)
      point.x -= part * (0.009 + (0.002 - 0.0016 * atRoot) * variation)
      point.y += part * (1 - atRoot) * 0.0022 * variation
      point.z += part * (1 - atRoot) * 0.0016 * variation
      point.y += part * arch * (sign > 0 ? 0.006 : 0.001)
      point.z += part * arch * 0.005
      point.y +=
        front *
        arch *
        (0.003 + 0.002 * variation) *
        T.MathUtils.smoothstep(point.y, 1.48, 1.59)
      point.y += part * (0.001 + 0.001 * variation)
      point.z += part * 0.003 + part * arch * 0.003
    }
    // Separate fine temple hairs from the main sweep.
    const wisps = id < curves.length && !long && pts[0].z > 0.09 && id % 8 === 0
    if (wisps) {
      for (let j = 0; j < pts.length; j++) {
        const t = j / (pts.length - 1)
        pts[j].z += 0.004 + 0.005 * Math.sin(Math.PI * t)
        pts[j].x -= sign * 0.009 * t
        pts[j].y -= 0.033 * t * t
        radius[j] *= 0.34
      }
    }
    // Ease abrupt changes in direction while retaining the roots and ends.
    if (!fine && id < curves.length) {
      const guide = pts.map((p) => p.clone())
      for (let j = 1; j < pts.length - 1; j++) {
        const p = pts[j]
        const mid = V().lerpVectors(guide[j - 1], guide[j + 1], 0.5)
        p.lerp(mid, long ? 0.23 : 0.32)
        if (long) {
          const t = j / (pts.length - 1)
          const wave = Math.sin(t * Math.PI)
          p.x +=
            sign *
            wave *
            (0.006 * Math.sin(t * 9 + 0.45 * variation) +
              0.003 * variation +
              (sign > 0 ? 0.009 : 0.001))
          p.z += wave * (0.006 + 0.004 * Math.cos(t * 10 + variation))
        }
      }
    }
    const curve = new T.CatmullRomCurve3(pts)
    const count = loose ? 22 : fine ? 10 : long ? 42 : 21
    const side = V(),
      previous = V()
    for (let i = 0; i <= count; i++) {
      const t = i / count,
        p = curve.getPoint(t),
        tangent = curve.getTangent(t)
      const normal = V(p.x, Math.max(0, p.y - 1.51), p.z - 0.015).normalize()
      side.crossVectors(normal, tangent).normalize()
      if (side.dot(previous) < 0) side.negate()
      previous.copy(side)
      const f = t * (pts.length - 1),
        k = Math.min(Math.floor(f), pts.length - 2)
      const w =
        T.MathUtils.lerp(radius[k], radius[k + 1], f - k) *
        (long ? 0.00345 : 0.00225)
      const blend = T.MathUtils.smoothstep(p.y, 1.29, 1.48)
      const start = positions.length / 3
      for (const s of [-1, 1]) {
        uv.push((s + 1) / 2, t)
        strandInfo.push(long ? 1 : loose ? 0.3 : 0, variation)
        directions.push(tangent.x, tangent.y, tangent.z)
        cardNormals.push(
          normal.x + s * 0.06 * side.x,
          normal.y + s * 0.06 * side.y,
          normal.z + s * 0.06 * side.z,
        )
        positions.push(
          p.x + s * w * side.x,
          p.y + s * w * side.y,
          p.z + s * w * side.z,
        )
        joints.push(head, spine, 0, 0)
        weights.push(blend, 1 - blend, 0, 0)
        const value =
          [0.98, 1.13, 1.26][row[0]] *
          (1 + s * 0.065 + variation * 0.095 + 0.055 * Math.sin(t * 9 + id))
        tones.push(value, value, value)
      }
      if (i)
        indices.push(start - 2, start, start - 1, start, start + 1, start - 1)
    }
  }
  const geo = new T.BufferGeometry()
  for (const [name, array] of Object.entries({
    position: positions,
    color: tones,
    normal: cardNormals,
    strandAxis: directions,
    skinWeight: weights,
  }))
    geo.setAttribute(
      name,
      new T.Float32BufferAttribute(array, name === 'skinWeight' ? 4 : 3),
    )
  geo.setAttribute('strandInfo', new T.Float32BufferAttribute(strandInfo, 2))
  geo.setAttribute('uv', new T.Float32BufferAttribute(uv, 2))
  geo.setAttribute('skinIndex', new T.Uint16BufferAttribute(joints, 4))
  geo.setIndex(indices)
  geo.normalizeNormals()
  const strands = new T.SkinnedMesh(geo, cardMaterial())
  strands.bind(skin.skeleton, skin.bindMatrix)
  strands.frustumCulled = false
  root.add(strands)
  // Capture only the change in surface normals, preserving the original seam smoothing.
  const temp = new T.BufferGeometry()
  const pos = skin.geometry.attributes.position.clone()
  temp.setAttribute('position', pos)
  temp.setIndex(skin.geometry.index)
  temp.computeVertexNormals()
  const before = temp.attributes.normal.array.slice()
  const offsets = new Float32Array(pos.count * 3)
  for (const [i, x, y, z] of delta) {
    offsets.set([x * 0.00001, y * 0.00001, z * 0.00001], 3 * i)
    for (let j = 0; j < 3; j++) pos.array[3 * i + j] += offsets[3 * i + j]
  }
  softenJaw(pos, skin.geometry.index.array, offsets)
  temp.computeVertexNormals()
  const normals = temp.attributes.normal.array.map((n, i) => n - before[i])
  return { strands, delta: { normals, offsets } }
}
// Relax only the cheeks and jaw. Share neighbours across UV splits so
// smoothing cannot open cracks. Keep eyelids, lips and nostrils intact.
function softenJaw(pos, index, offsets) {
  const groups = new Map(),
    vertices = []
  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i),
      y = pos.getY(i),
      z = pos.getZ(i)
    if (y < 1.37 || y > 1.49 || z < 0.035 || Math.abs(x) > 0.092) continue
    const key = x + ',' + y + ',' + z
    let node = groups.get(key)
    if (!node) {
      const mask =
        T.MathUtils.smoothstep(y, 1.395, 1.416) *
        T.MathUtils.smoothstep(z, 0.052, 0.09) *
        T.MathUtils.smoothstep(Math.abs(x), 0.019, 0.039) *
        (1 - T.MathUtils.smoothstep(y, 1.44, 1.48))
      node = { point: V(x, y, z), links: new Set(), mask }
      groups.set(key, node)
    }
    vertices[i] = node
  }
  for (let i = 0; i < index.length; i += 3) {
    for (let j = 0; j < 3; j++) {
      const a = vertices[index[i + j]],
        b = vertices[index[i + ((j + 1) % 3)]]
      if (a && b && a !== b) {
        a.links.add(b)
        b.links.add(a)
      }
    }
  }
  const sum = V()
  for (let pass = 0; pass < 4; pass++) {
    for (const node of groups.values()) {
      if (!node.mask || node.links.size < 4) continue
      sum.set(0, 0, 0)
      for (const link of node.links) sum.add(link.point)
      node.next = node.point
        .clone()
        .lerp(sum.multiplyScalar(1 / node.links.size), node.mask * 0.53)
    }
    for (const node of groups.values()) if (node.next) node.point = node.next
  }
  vertices.forEach(({ point }, i) => {
    sum.fromBufferAttribute(pos, i).sub(point)
    offsets[i * 3] -= sum.x
    offsets[i * 3 + 1] -= sum.y
    offsets[i * 3 + 2] -= sum.z
    pos.setXYZ(i, point.x, point.y, point.z)
  })
}
