// Local offsets in millimetres. Each row gives the centre, falloff radii
// and maximum displacement on one side of the face.
export const groups = {
  Основа: {
    face: 'Ширина лица',
    eyeSize: 'Размер глаз',
    nose: 'Размер носа',
    lips: 'Объём губ',
    chin: 'Подбородок',
  },
  Контур: {
    jawWidth: ['Ширина челюсти', 56, -44, 32, 31, 6, 0, 0],
    jawLevel: ['Высота углов челюсти', 59, -47, 28, 30, 0, 5, 0],
    chinWidth: ['Ширина подбородка', 17, -69, 17, 17, 3, 0, 0],
    chinDepth: ['Выступ подбородка', 0, -66, 26, 19, 0, 0, 5],
    chinLength: ['Длина подбородка', 0, -76, 40, 22, 0, -5, 0],
    temple: ['Ширина висков', 67, 36, 22, 37, 3, 0, 0],
  },
  'Скулы и щёки': {
    cheekWidth: ['Ширина скул', 55, 3, 27, 22, 5, 0, 0],
    cheekHeight: ['Высота скул', 49, 1, 27, 21, 0, 4, 0],
    cheekDepth: ['Выступ скул', 48, 6, 23, 17, 0, 0, 4],
    cheeks: ['Полнота щёк', 48, -22, 24, 24, 3, 0, 4],
    lowerCheek: ['Объём у челюсти', 40, -42, 18, 18, 2, 0, 3],
  },
  Глаза: {
    eyelid: ['Изгиб верхнего века', 32, 36, 13, 7, 0, 1.8, 0],
    underEye: ['Объём под глазами', 32, 16, 19, 9, 0, 0, 2],

    spacing: ['Расстояние между глазами', 32, 30, 29, 21, 3, 0, 0],
    eyeLevel: ['Высота глаз', 32, 30, 29, 21, 0, 3, 0],
    sockets: ['Глубина посадки', 32, 30, 29, 22, 0, 0, -3],
    outerEye: ['Внешние уголки', 47, 29, 12, 12, 0, 2, 0],
    innerEye: ['Внутренние уголки', 17, 29, 10, 11, 0, 1.5, 0],
    eyeWidth: ['Ширина глаз', 46, 30, 14, 13, 2, 0, 0],
  },
  Брови: {
    browLevel: ['Высота бровей', 34, 45, 36, 15, 0, 3, 0],
    browArch: ['Изгиб бровей', 37, 47, 11, 12, 0, 2, 0],
    browTail: ['Наклон кончиков', 52, 44, 12, 14, 0, 3, 0],
    browGap: ['Расстояние между бровями', 16, 44, 13, 13, 3, 0, 0],
    browLength: ['Длина бровей', 50, 44, 15, 13, 3, 0, 0],
  },
  Нос: {
    noseSlope: ['Изгиб спинки носа', 0, 6, 9, 13, 0, 0, 3],
    bridge: ['Высота переносицы', 0, 23, 11, 19, 0, 0, 3],
    bridgeWidth: ['Ширина переносицы', 7, 14, 7, 18, 1.6, 0, 0],
    noseLength: ['Длина носа', 0, -9, 16, 19, 0, -3, 0],
    tip: ['Выступ кончика', 0, -7, 11, 11, 0, 0, 4],
    tipWidth: ['Ширина кончика', 5, -7, 6, 9, 1.5, 0, 0],
    nostrils: ['Ширина крыльев', 14, -14, 9, 10, 2.4, 0, 0],
    wingLevel: ['Высота крыльев', 14, -14, 8, 9, 0, 2, 0],
  },
  Рот: {
    mouthWidth: ['Ширина рта', 21, -37, 17, 16, 4, 0, 0],
    mouthLevel: ['Высота рта', 0, -37, 32, 17, 0, 3, 0],
    mouthDepth: ['Выступ губ', 0, -37, 27, 15, 0, 0, 3],
    corners: ['Уголки губ', 22, -37, 10, 10, 0, 2.5, 0],
    upperLip: ['Верхняя губа', 0, -32, 16, 5, 0, 1, 1.5],
    lowerLip: ['Нижняя губа', 0, -42, 16, 5, 0, -1, 1.5],
    cupid: ['Изгиб верхней губы', 6, -31, 5, 6, 0, 1.5, 0],
  },
}
const shapes = Object.values(groups)
  .slice(1)
  .reduce((all, g) => Object.assign(all, g), {})
export const neutral = {}
for (const key in shapes) neutral[key] = 50

// Profiles combine five outlines with four sets of central features.
export const portraits = []
for (const [face, jawWidth, chinLength, cheekWidth, cheeks] of [
  [32, 22, 67, 61, 32],
  [77, 81, 39, 68, 51],
  [64, 29, 55, 80, 40],
  [43, 54, 81, 38, 24],
  [71, 49, 21, 47, 82],
]) {
  for (const [
    eyeSize,
    spacing,
    outerEye,
    browArch,
    nose,
    tip,
    lips,
    mouthWidth,
  ] of [
    [76, 65, 72, 78, 32, 30, 65, 42],
    [39, 32, 37, 26, 72, 76, 41, 70],
    [57, 76, 45, 65, 53, 60, 78, 59],
    [46, 46, 79, 34, 41, 48, 31, 34],
  ]) {
    portraits.push({
      ...neutral,
      face,
      jawWidth,
      chinLength,
      cheekWidth,
      cheeks,
      eyeSize,
      spacing,
      outerEye,
      browArch,
      nose,
      tip,
      lips,
      mouthWidth,
      chin: chinLength,
    })
  }
}

export function sculptor(parts, sex) {
  const scale = sex ? 900 : 1000
  const meshes = ['skin', 'eyes', 'lashes', 'brows'].map((name) => {
    const geo = parts[name].geometry,
      pos = geo.attributes.position,
      rest = pos.clone()
    if (name === 'skin') geo.setAttribute('faceRest', rest)
    const offsets = []
    for (let i = 0; i < pos.count; i++) {
      const x = pos.getX(i) * scale,
        y = (pos.getY(i) - (sex ? 1.601 : 1.469)) * scale,
        z = (pos.getZ(i) - (sex ? 0.047 : 0.041)) * scale
      if (y < -120 || y > 110 || Math.abs(x) > 105 || z < -2) continue
      const front = Math.max(0, Math.min(1, (z - 5) / 48))
      offsets.push([i, x, y, front * front * (3 - 2 * front)])
    }
    const normal = geo.attributes.normal
    return { pos, rest, offsets, normal, base: normal.clone() }
  })
  const keys = Object.keys(shapes)
  let previous = ''
  return (a, force, delta) => {
    const signature = Boolean(delta) + ':' + keys.map((k) => a[k]).join(',')
    if (!force && signature === previous) return
    previous = signature
    const active = keys
      .filter((k) => a[k] !== 50)
      .map((k) => [...shapes[k], (a[k] - 50) / (50 * scale)])
    for (const { pos, rest, offsets, normal, base } of meshes) {
      const studio = delta && pos === meshes[0].pos
      for (const [i, x, y, front] of offsets) {
        // Transform the original smooth normal by the cofactor of the
        // deformation gradient. Preserve welded normals across UV seams.
        const side = Math.tanh(x / 6)
        let xx = 1,
          xy = 0,
          yx = 0,
          yy = 1,
          zx = 0,
          zy = 0
        let dx = 0,
          dy = 0,
          dz = 0
        for (const [, cx, cy, w, h, u, v, d, strength] of active) {
          const r = ((Math.abs(x) - cx) / w) ** 2 + ((y - cy) / h) ** 2
          if (r > 6) continue
          const f = Math.exp(-r) * strength * front
          const fx =
            (-2 * (Math.abs(x) - cx) * Math.sign(x) * f * scale) / (w * w)
          const fy = (-2 * (y - cy) * f * scale) / (h * h)
          xx += u * (fx * side + (f * scale * (1 - side * side)) / 6)
          xy += u * fy * side
          yx += v * fx
          yy += v * fy
          zx += d * fx
          zy += d * fy
          dx += u * f
          dy += v * f
          dz += d * f
        }
        const nx = base.getX(i),
          ny = base.getY(i),
          nz = base.getZ(i)
        const a = yy * nx - yx * ny + (yx * zy - yy * zx) * nz
        const b = xx * ny - xy * nx + (xy * zx - xx * zy) * nz
        const c = (xx * yy - xy * yx) * nz
        const length = active.length ? Math.hypot(a, b, c) || 1 : 1
        normal.setXYZ(i, a / length, b / length, c / length)
        if (studio) {
          normal.setXYZ(
            i,
            normal.getX(i) + delta.normals[i * 3],
            normal.getY(i) + delta.normals[i * 3 + 1],
            normal.getZ(i) + delta.normals[i * 3 + 2],
          )
        }
        pos.setXYZ(
          i,
          rest.getX(i) + dx * side + (studio ? delta.offsets[i * 3 + 0] : 0),
          rest.getY(i) + dy + (studio ? delta.offsets[i * 3 + 1] : 0),
          rest.getZ(i) + dz + (studio ? delta.offsets[i * 3 + 2] : 0),
        )
      }
      normal.needsUpdate = true
      pos.needsUpdate = true
    }
  }
}

// Studio offsets at the slider midpoint, from natural to stylized.
const studioOffsets = {
  jawWidth: [-22, -30],
  jawLevel: [0, 16],
  chinWidth: [-20, -32],
  chinLength: [-24, -31],
  chinDepth: [0, -13],
  lowerCheek: [16, 3],
  cheekHeight: [16, 19],
  cheekWidth: [-10, 8],
  cheeks: [0, 12],
  eyeLevel: [-20, -22],
  outerEye: [22, 18],
  eyeWidth: [0, 14],
  browLevel: [22, 28],
  browArch: [-15, -20],
  noseLength: [-24, -28],
  noseSlope: [0, -18],
  bridge: [0, -15],
  nostrils: [0, -22],
  tip: [-15, -26],
  mouthLevel: [18, 24],
  mouthWidth: [10, -11],
  upperLip: [6, 3],
  cupid: [0, 14],
  corners: [0, -12],
}

export function studioContour(contour, style) {
  for (const [key, [base, target]] of Object.entries(studioOffsets)) {
    const v = contour[key] / 100
    const offset = base + (target - base) * style
    // Rational easing stays monotonic even for offsets over 25 points.
    contour[key] = (100 * v * (50 + offset)) / (50 + offset * (2 * v - 1))
  }
}
