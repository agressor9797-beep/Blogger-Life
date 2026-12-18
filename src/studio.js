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
    tones = []
  for (const row of curves) {
    const pts = [],
      radius = []
    for (let i = 1; i < row.length; i += 4) {
      pts.push(V(row[i], row[i + 1], row[i + 2]).multiplyScalar(0.0001))
      radius.push(row[i + 3] / 100)
    }
    const curve = new T.CatmullRomCurve3(pts)
    const count = pts.length === 9 ? 22 : 14
    const side = V(),
      previous = V()
    for (let i = 0; i <= count; i++) {
      const t = i / count,
        p = curve.getPoint(t),
        tangent = curve.getTangent(t)
      if (pts.length === 9) {
        const fall = 1 - T.MathUtils.smoothstep(p.y, 1.19, 1.36)
        p.x *= 1 - 0.19 * fall
        p.z += 0.025 * fall
        p.y -= 0.088 * fall
      }
      const normal = V(p.x, Math.max(0, p.y - 1.51), p.z - 0.015).normalize()
      side.crossVectors(normal, tangent).normalize()
      if (side.dot(previous) < 0) side.negate()
      previous.copy(side)
      const f = t * (pts.length - 1),
        k = Math.min(Math.floor(f), pts.length - 2)
      const w =
        T.MathUtils.lerp(radius[k], radius[k + 1], f - k) *
        (pts.length === 9 ? 0.00112 : 0.00077)
      const blend = T.MathUtils.smoothstep(p.y, 1.29, 1.48)
      const start = positions.length / 3
      for (const s of [-1, 1]) {
        positions.push(
          p.x + s * w * side.x,
          p.y + s * w * side.y,
          p.z + s * w * side.z,
        )
        joints.push(head, spine, 0, 0)
        weights.push(blend, 1 - blend, 0, 0)
        const value = [0.68, 1.1, 1.7][row[0]] * (1 + s * 0.21)
        tones.push(value, value, value)
      }
      if (i)
        indices.push(start - 2, start - 1, start, start, start - 1, start + 1)
    }
  }
  const geo = new T.BufferGeometry()
  for (const [name, array] of Object.entries({
    position: positions,
    color: tones,
    skinWeight: weights,
  }))
    geo.setAttribute(
      name,
      new T.Float32BufferAttribute(array, name === 'skinWeight' ? 4 : 3),
    )
  geo.setAttribute('skinIndex', new T.Uint16BufferAttribute(joints, 4))
  geo.setIndex(indices)
  geo.computeVertexNormals()
  const strands = new T.SkinnedMesh(
    geo,
    new T.MeshStandardMaterial({
      side: T.DoubleSide,
      vertexColors: true,
      roughness: 0.65,
    }),
  )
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
  temp.computeVertexNormals()
  const normals = temp.attributes.normal.array.map((n, i) => n - before[i])
  return { strands, delta: { normals, offsets } }
}
