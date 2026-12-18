// The eyes lead each head turn. Angles are in radians, gaze in iris UVs.
const beats = [
  // time, glance, lift, smile, brow
  [0, 0, 0, 0.07, 0.05],
  [1.35, -0.021, 0.004, 0.09, 0.13],
  [2.28, 0, 0, 0.16, 0.17],
  [2.82, 0, 0, 0.37, 0.11],
  [4.1, 0.003, 0, 0.19, 0.05],
  [5.36, 0.017, 0.007, 0.08, 0.04],
  [6.24, 0.006, -0.009, 0.03, 0.25],
  [7.03, 0, 0, 0.06, 0.12],
  [8.52, 0, 0, 0.13, 0.06],
  [10.26, -0.006, 0.002, 0.21, 0.08],
  [11.35, 0, 0, 0.09, 0.04],
]
const blinks = [1.31, 4.52, 5.34, 8.05, 11.31]
export function expressionAt(state, look, time, dt, mood, portrait, turn) {
  const t = time % 12.24
  let beat = beats[0]
  for (const next of beats) {
    if (next[0] > t) break
    beat = next
  }
  const [, glance, lift, smile, brow] = beat
  const follow = 1 - Math.exp(-dt * 20)
  const contact = Math.sin(turn) * Math.max(0, Math.cos(turn))
  look.x +=
    (glance + 0.014 * contact + 0.0016 * Math.sin(time * 5.4) - look.x) * follow
  look.y += (lift + 0.0014 * Math.sin(time * 3.1) - look.y) * follow
  state.yaw += (-glance * 3.8 - state.yaw) * (1 - Math.exp(-dt * 4))
  const target = mood ? [0, 0.052, portrait ? 0.34 : 0.53, -0.01][mood] : smile
  state.smile +=
    (target + 0.013 * Math.sin(time * 2.7) - state.smile) *
    (1 - Math.exp(-dt * 3.9))
  const targetBrow = mood ? [0, 0.04, 0.14, 0.42][mood] : brow
  state.brow +=
    (targetBrow + 0.018 * Math.sin(time * 2.1) - state.brow) *
    (1 - Math.exp(-dt * 6.7))
  const lid = 0.026 + 0.15 * state.smile - 0.2 * state.brow + lift * 1.6
  state.lid += (lid - state.lid) * (1 - Math.exp(-dt * 8))
  let blink = 0
  for (const peak of blinks) {
    const phase = Math.abs(t - peak) / (t < peak ? 0.094 : 0.165)
    if (phase < 1) blink = 1 - phase * phase * (3 - 2 * phase)
  }
  return blink + state.lid * (1 - blink)
}
