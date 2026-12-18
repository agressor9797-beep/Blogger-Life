import {
  CatmullRomCurve3,
  Vector3,
  BufferGeometry,
  Float32BufferAttribute,
  Uint16BufferAttribute,
  MathUtils,
} from 'three'

// Cross sections of two continuous swept surfaces, in rig millimetres.
// Each column follows a lock from the part to the shoulder and the tips.
function sections(s) {
  const open = s < 0
  const front = [
    [
      [0, 1573, 144],
      [0, 1599, 135],
      [0, 1621, 108],
      [0, 1632, 79],
    ],
    [
      [25, 1561, 149],
      [32, 1590, 147],
      [35, 1611, 123],
      [42, 1626, 82],
    ],
    [
      [open ? 51 : 27, 1535, open ? 132 : 158],
      [59, 1557, 147],
      [73, 1584, 122],
      [80, 1593, 76],
    ],
    [
      [open ? 62 : 33, 1495, open ? 117 : 161],
      [77, 1507, 146],
      [92, 1528, 118],
      [101, 1537, 75],
    ],
    [
      [open ? 70 : 55, 1449, 122],
      [87, 1455, 149],
      [102, 1460, 128],
      [110, 1465, 76],
    ],
    [
      [open ? 70 : 74, 1396, 120],
      [89, 1397, 144],
      [105, 1399, 125],
      [112, 1402, 85],
    ],
    [
      [63, 1335, 133],
      [81, 1332, 152],
      [98, 1330, 143],
      [108, 1335, 110],
    ],
    [
      [63, 1260, 170],
      [80, 1265, 185],
      [99, 1255, 174],
      [108, 1260, 154],
    ],
    [
      [85, 1165, 177],
      [97, 1168, 193],
      [112, 1174, 182],
      [123, 1170, 164],
    ],
    [
      [94, 1101, 153],
      [99, 1065, 164],
      [110, 1086, 154],
      [117, 1118, 148],
    ],
  ]
  const rear = [
    [
      [0, 1623, 92],
      [0, 1633, 60],
      [0, 1623, 21],
      [0, 1607, -10],
      [0, 1583, -38],
      [0, 1555, -58],
    ],
    [
      [40, 1616, 98],
      [42, 1623, 61],
      [34, 1617, 13],
      [25, 1600, -26],
      [14, 1576, -49],
      [0, 1543, -64],
    ],
    [
      [76, 1580, 97],
      [82, 1593, 54],
      [71, 1582, -5],
      [53, 1568, -43],
      [29, 1541, -62],
      [0, 1526, -69],
    ],
    [
      [95, 1520, 104],
      [103, 1534, 51],
      [97, 1528, -14],
      [76, 1517, -51],
      [41, 1501, -70],
      [0, 1490, -74],
    ],
    [
      [101, 1451, 107],
      [111, 1463, 48],
      [107, 1457, -18],
      [82, 1441, -56],
      [45, 1433, -73],
      [0, 1423, -78],
    ],
    [
      [97, 1396, 95],
      [114, 1400, 36],
      [109, 1390, -31],
      [91, 1382, -65],
      [48, 1375, -78],
      [0, 1369, -82],
    ],
    [
      [101, 1340, 10],
      [118, 1344, -24],
      [113, 1335, -64],
      [94, 1322, -83],
      [51, 1315, -92],
      [0, 1310, -96],
    ],
    [
      [96, 1265, -64],
      [125, 1262, -73],
      [117, 1251, -90],
      [96, 1244, -100],
      [55, 1238, -105],
      [0, 1232, -108],
    ],
    [
      [92, 1115, -58],
      [139, 1112, -73],
      [121, 1102, -94],
      [101, 1094, -109],
      [61, 1080, -114],
      [0, 1073, -117],
    ],
    [
      [93, 1011, -53],
      [137, 990, -67],
      [117, 966, -90],
      [88, 941, -102],
      [46, 926, -106],
      [0, 930, -110],
    ],
  ]
  // Share the temple boundary down to the split above the shoulder.
  for (let i = 0; i < 6; i++) rear[i][0] = front[i][3]
  // Fold the inner edge under the roots, so the part meets the forehead
  // in profile. Below the temples this becomes a narrow rounded lip.
  for (const [i, row] of front.entries()) {
    const [x, y, z] = row[0]
    const depth = [21, 22, open ? 18 : 13, 7, 5, 4, 4, 5, 4, 2][i]
    row.unshift([x + (i ? 2 : 0), y - 1, z - depth])
  }
  return [front, rear]
}

export function hairGeometry(head, spine) {
  const pos = [],
    uv = [],
    axes = [],
    weights = [],
    joints = [],
    info = [],
    indices = []
  for (const s of [-1, 1])
    for (const layer of [0, 1, 2, 3, 4]) {
      const back = layer === 1 ? 1 : 0
      const wispy = layer > 1
      const rows = sections(s)[back]
      const width = wispy ? 4 : back ? 44 : 30,
        length = 64
      const base = pos.length / 3
      const cross = rows.map(
        (row) =>
          new CatmullRomCurve3(
            row.map(([x, y, z]) =>
              new Vector3(x * s, y, z).multiplyScalar(0.001),
            ),
          ),
      )
      for (let i = 0; i <= width; i++) {
        const u = i / width
        const path = new CatmullRomCurve3(
          cross.map((c, index) => {
            if (!wispy) return c.getPoint(u)
            const outside = layer === 4
            const base = c.getPoint(outside ? 0.83 : layer === 2 ? 0.24 : 0.31)
            const arc = Math.sin((index * Math.PI) / 9)
            const spread = (u - 0.5) * (layer === 3 ? 0.005 : 0.0024)
            base.x +=
              s *
              arc *
              ((outside ? 0.004 : -0.003) +
                0.0035 * Math.sin(index * 1.6 + layer + s) +
                spread)
            base.z += arc * (outside ? 0.008 : 0.004) + spread
            base.y += index >= 6 ? (index - 5) * 0.005 * (layer - 1) : 0
            return base
          }),
        )
        const phase = u * (back ? 41 : 23) + s * 0.8
        for (let j = 0; j <= length; j++) {
          const t = j / length,
            p = path.getPoint(t),
            axis = path.getTangent(t)
          const edge = Math.sin(Math.PI * u),
            fall = MathUtils.smoothstep(t, 0.42, 1)
          const groove = wispy
            ? 0
            : 0.0024 * Math.sin(phase + t * 2) +
              0.0012 * Math.cos(phase * 2 - t * 3)
          p.z +=
            (back ? -1 : 1) * edge * groove * MathUtils.smoothstep(t, 0, 0.14)
          p.x +=
            s *
            fall *
            edge *
            (wispy ? 0 : 1) *
            (0.006 * Math.sin(t * 10 + s) + groove * 2)
          p.y +=
            (wispy ? 0 : edge) *
            fall ** 4 *
            (0.013 * Math.sin(phase) + 0.008 * Math.cos(phase * 1.7))
          const blend = MathUtils.smoothstep(p.y, 1.31, 1.46)
          pos.push(p.x, p.y, p.z)
          axes.push(axis.x, axis.y, axis.z)
          weights.push(blend, 1 - blend, 0, 0)
          joints.push(head, spine, 0, 0)
          info.push(s, back, wispy ? 1 : 0)
          uv.push(u, t)
          if (i && j) {
            const k = base + i * (length + 1) + j,
              a = k - length - 1
            indices.push(a - 1, a, k, k, k - 1, a - 1)
          }
        }
      }
    }
  const geo = new BufferGeometry()
  for (const [key, array, size] of [
    ['position', pos, 3],
    ['uv', uv, 2],
    ['strandAxis', axes, 3],
    ['strandInfo', info, 3],
    ['skinWeight', weights, 4],
  ])
    geo.setAttribute(key, new Float32BufferAttribute(array, size))
  geo.setAttribute('skinIndex', new Uint16BufferAttribute(joints, 4))
  geo.setIndex(indices)
  geo.computeVertexNormals()
  return geo
}
