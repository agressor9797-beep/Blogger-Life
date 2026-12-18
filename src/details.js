import { T, V, group, ring, line, loft, batch, pi } from './mesh'

const gold = new T.MeshStandardMaterial({
  color: 0xffcd78,
  roughness: 0.27,
  metalness: 0.32,
})
export function details(b, sex) {
  const scale = sex ? 1.08 : 1
  const earrings = group(b.head)
  for (const s of [-1, 1]) {
    const stud = group(earrings, s * 0.078, sex ? -0.006 : -0.015, 0.004)
    ring(stud, gold, 0, 0, 0, 0.003, 0.0019)
    ring(stud, gold, 0, -0.018, 0, 0.016, 0.00165).rotation.y = s * 0.78
  }
  batch(earrings)
  const hat = group(b.head, 0, 0, 0.006)
  const fabric = '#384263',
    brim = '#505e83'
  const rib = ([x, y, z], a) => [
    x * (1 + 0.008 * Math.cos(a * 56)),
    y,
    z * (1 + 0.008 * Math.cos(a * 56)),
  ]
  loft(
    hat,
    fabric,
    [
      [0.061, 0.095, 0.123],
      [0.098, 0.097, 0.12],
      [0.131, 0.086, 0.102],
      [0.162, 0.069, 0.083],
      [0.182, 0.041, 0.046],
      [0.191, 0.018, 0.021],
      [0.192, 0, 0],
    ],
    112,
    rib,
  )
  loft(
    hat,
    brim,
    [
      [0.054, 0.087, 0.104],
      [0.054, 0.103, 0.124],
      [0.059, 0.105, 0.126],
      [0.093, 0.103, 0.124],
      [0.097, 0.099, 0.12],
      [0.097, 0.092, 0.113],
    ],
    112,
    rib,
  )
  for (let i = 0; i < 3; i++)
    line(
      hat,
      i === 1 ? '#ffffff' : '#65efcc',
      0.002,
      [
        [-0.032 + i * 0.007, 0.067, 0.126],
        [-0.027 + i * 0.007, 0.081, 0.127],
      ],
      3,
    )
  batch(hat)
  const watch = group(
    b.lowerarm_l,
    ...b.hand_l.position.clone().multiplyScalar(0.84).toArray(),
  )
  watch.quaternion.setFromUnitVectors(
    V(0, 1, 0),
    b.hand_l.position.clone().normalize(),
  )
  loft(
    watch,
    '#282638',
    [
      [-0.012, 0.037, 0.037],
      [-0.011, 0.041, 0.041],
      [0.011, 0.041, 0.041],
      [0.012, 0.037, 0.037],
      [-0.012, 0.037, 0.037],
    ],
    36,
  )
  let dial = group(watch, 0.04, 0, 0)
  dial.rotation.y = pi / 2
  ring(dial, gold, 0, 0, 0.005, 0.019, 0.002)
  loft(dial, '#192537', [
    [-0.004, 0.019, 0.019],
    [0.005, 0.019, 0.019],
    [0.005, 0, 0],
  ]).rotation.x = pi / 2
  line(
    dial,
    '#8dfddd',
    0.0012,
    [
      [-0.011, 0.007, 0.006],
      [0, 0, 0.006],
      [0.006, 0.007, 0.006],
    ],
    6,
  )
  batch(watch)
  earrings.scale.set(1, scale, scale)
  const bucket = group(b.head, 0, 0, 0.006)
  const denim = '#284760'
  loft(
    bucket,
    denim,
    [
      [0.064, 0.099, 0.125],
      [0.075, 0.1, 0.127],
      [0.143, 0.088, 0.109],
      [0.154, 0.083, 0.101],
      [0.159, 0.066, 0.079],
      [0.161, 0, 0],
    ],
    64,
  )
  loft(
    bucket,
    denim,
    [
      [0.046, 0.143, 0.162],
      [0.048, 0.144, 0.163],
      [0.067, 0.123, 0.144],
      [0.081, 0.099, 0.124],
      [0.076, 0.092, 0.121],
      [0.065, 0.118, 0.141],
      [0.046, 0.143, 0.162],
    ],
    64,
  )
  loft(
    bucket,
    '#51b5a8',
    [
      [0.083, 0.101, 0.128],
      [0.094, 0.099, 0.126],
    ],
    64,
  )
  for (let s of [-1, 1])
    ring(bucket, gold, s * 0.057, 0.115, 0.096, 0.0037, 0.001).rotation.y =
      s * 0.73
  batch(bucket)
  return { earrings, hat, watch, bucket }
}
// Follow the garment surface under each side of the necklace, in spine rest space.
export function necklace(b, top, sex, midnight) {
  const factor = sex ? 1.095 : 1
  const origin = b.spine_03
  const chain = group(
    origin,
    0,
    sex ? -1.15872 : -1.0597,
    sex ? 0.02418 : -0.012,
  )
  const pts = [],
    v = V(),
    samples = []
  for (let i = 0; i < top.geometry.attributes.position.count; i++) {
    T.Mesh.prototype.getVertexPosition.call(top, i, v)
    if (Math.abs(v.x) < 0.14 && v.y > 1.08 * factor && v.z > 0)
      samples.push(v.clone())
  }
  for (let i = -13; i <= 13; i++) {
    let x = i * (midnight ? 0.0049 : 0.006) * factor,
      y = (1.174 + 0.157 * (Math.abs(i) / 13) ** 1.55) * factor
    let z = 0.06 * factor
    for (let p of samples) {
      const d = Math.hypot(p.x - x, p.y - y)
      if (d < 0.09) z = Math.max(z, p.z - 0.6 * d)
    }
    pts.push([x, y, z + (midnight ? 0.009 : 0.016)])
  }
  for (let i = 0; i < 3; i++)
    for (let j = 1; j < 26; j++)
      pts[j][2] = Math.max(pts[j][2], 0.5 * (pts[j - 1][2] + pts[j + 1][2]))
  // Continue over the collar and around the nape, so no loose ends
  // are visible from the side. The top of a high collar conceals the clasp.
  const path = [...pts]
  for (const s of [-1, 1]) {
    const edge = pts[s < 0 ? 0 : 26]
    for (const [x, y, z] of [
      [0.08, 1.35, edge[2] * 0.74],
      [0.079, 1.365, 0.04],
      [0.075, 1.363, -0.012],
      [0.057, 1.343, -0.053],
      [0.029, 1.334, -0.068],
      [0, 1.333, -0.071],
    ]) {
      const point = [
        s * x * factor * (midnight ? 0.81 : 1),
        (y - (midnight ? 0.012 : 0)) * factor,
        z * factor,
      ]
      if (s < 0) path.unshift(point)
      else path.push(point)
    }
  }
  line(chain, gold, midnight ? 0.00155 : 0.0029, path, 72)
  if (midnight) {
    const [, y, z] = pts[13]
    line(chain, gold, 0.0035, [
      [0, y, z],
      [0, y - 0.058, z + 0.012],
    ])
    line(chain, gold, 0.0035, [
      [-0.017, y - 0.019, z + 0.005],
      [0.017, y - 0.019, z + 0.005],
    ])
    line(
      chain,
      gold,
      0.00115,
      path.map(([x, y, z]) => [x, y + Math.max(0, 1.33 - y) * 0.34, z]),
      72,
    )
  } else
    ring(chain, gold, 0, pts[13][1] - 0.015, pts[13][2] + 0.005, 0.014, 0.003)
  batch(chain)
  return chain
}
