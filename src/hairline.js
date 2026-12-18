// The short hairs follow the forehead, then turn back into the swept fringe.
// Coordinates use the same tenths of a millimetre as the studio guides.
export function hairlineGuides() {
  const guides = []
  for (const s of [-1, 1]) {
    for (let i = 0; i < 24; i++) {
      const phase = Math.sin(i * 12.31 + s)
      const u = i / 24
      const start = 0.008 + 0.82 * u
      const span = 0.16 + 0.16 * (1 + phase)
      const row = [i % 3]
      for (let j = 0; j <= 8; j++) {
        const t = j / 8
        const a = start + span * t
        const arc = Math.sin(t * Math.PI)
        const x = s * (695 * a + 12 * phase * arc)
        const y =
          15747 -
          185 * a -
          270 * a * a +
          45 * arc +
          38 * phase +
          (s > 0 ? 32 : 0)
        const z = 1427 - 123 * a * a + 31 * arc + 14 * phase
        row.push(x, y, z, (0.15 + arc) * (0.65 + 0.35 * Math.cos(i * 7.1)) * 78)
      }
      guides.push(row)
    }
  }
  return guides
}

// Fill the gap between the crown and swept front with overlapping arcs.
export function crownGuides() {
  const guides = []
  for (const s of [-1, 1]) {
    for (let i = 0; i < 24; i++) {
      const row = [0]
      const u = i / 23
      for (let j = 0; j <= 12; j++) {
        const t = j / 12,
          a = t * 1.52
        const z = 90 + u * 1130 + Math.sin(a) * (180 - 190 * u)
        const x = s * (1040 - 120 * u) * Math.sin(a)
        const y =
          15130 +
          (1190 + 56 * Math.sin(Math.PI * u) - 168 * u * u) * Math.cos(a) -
          200 * u * t
        row.push(x, y, z, 240 * (1 - 0.89 * t ** 5))
      }
      guides.push(row)
    }
  }
  return guides
}

// Short arcs lift away from the crown and return to it. The longer
// temple hairs taper down beside the face. Keep their shape stable on reload.
export function flyawayGuides() {
  const guides = []
  for (const side of [-1, 1]) {
    for (let i = 0; i < 8; i++) {
      const row = [1]
      const phase = Math.sin(7.43 * i + side)
      const temple = i >= 5
      for (let j = 0; j <= 14; j++) {
        const t = j / 14
        const arc = Math.sin(t * Math.PI)
        const a = 0.1 + i * 0.16 + (0.83 + 0.18 * phase) * t
        const x = temple
          ? 704 + 260 * t + 95 * arc + phase * 58 + 48 * Math.sin(6 * t + i)
          : (991 + (54 + 33 * phase) * arc) * Math.sin(a)
        const y = temple
          ? 15560 - (1110 + 225 * phase) * t
          : 15110 + (1178 + (76 + 42 * phase) * arc) * Math.cos(a)
        const z = temple
          ? 1290 - 185 * t + 55 * phase
          : 340 + 138 * i + 70 * phase + 90 * arc
        row.push(side * x, y, z, (9 + 22 * arc) * (1 - 0.6 * t * t))
      }
      guides.push(row)
    }
  }
  return guides
}
