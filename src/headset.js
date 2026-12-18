import { T, group, line, ring, loft, batch, pi } from './mesh'
// A removable over-ear headset. Revolved pads, bezel and driver, sprung band.
export function headset(bone, sex) {
  let root = group(bone, 0, 0.002, 0),
    black = '#232338',
    milk = '#eae2fb'
  let w = sex ? 0.099 : 0.095,
    h = sex ? 0.177 : 0.165
  let arch = [
    [-w, 0, 0],
    [-w, 0.08, 0],
    [-w * 0.78, h - 0.03, 0],
    [0, h, 0],
    [w * 0.78, h - 0.03, 0],
    [w, 0.08, 0],
    [w, 0, 0],
  ]
  line(root, black, 0.012, arch, 44, 12)
  line(
    root,
    milk,
    0.008,
    arch.map(([x, y, z]) => [x * 1.065, y * 1.035, z]),
    44,
  )
  for (let s of [-1, 1]) {
    let pad = group(root, w * s, 0, 0)
    pad.rotation.z = (-s * pi) / 2
    loft(
      pad,
      black,
      [
        [-0.023, 0, 0],
        [-0.021, 0.038, 0.03],
        [-0.016, 0.046, 0.039],
        [-0.002, 0.048, 0.04],
        [0.003, 0.045, 0.036],
        [0.006, 0.035, 0.03],
        [0.006, 0, 0],
      ],
      40,
    )
    loft(
      pad,
      milk,
      [
        [0.003, 0.044, 0.036],
        [0.016, 0.043, 0.036],
        [0.022, 0.038, 0.032],
        [0.024, 0.03, 0.027],
        [0.024, 0, 0],
      ],
      40,
    )
    ring(pad, '#21bda8', 0, 0.024, 0, 0.023, 0.0025).rotation.x = pi / 2
  }
  batch(root)
  return root
}
