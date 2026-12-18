import { hairGeometry } from './hairline'
import { hairMaterial } from './cards'
import { T, V } from './mesh'

export async function studioHead(root, skin, bones) {
  const response = await fetch('studio.json')
  if (!response.ok) throw Error('Studio ' + response.status)
  const { delta } = await response.json()
  const head = skin.skeleton.bones.indexOf(bones.head)
  const spine = skin.skeleton.bones.indexOf(bones.spine_03)
  const geo = hairGeometry(head, spine)
  const strands = new T.SkinnedMesh(geo, hairMaterial())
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
