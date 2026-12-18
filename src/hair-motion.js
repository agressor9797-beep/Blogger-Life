// Two damped sections per side. The ends follow the moving middle section.
export function stepHair(state, turn, dt, length) {
  const x = (state.offsets ??= new Float32Array(4))
  const v = (state.velocities ??= new Float32Array(4))
  const delta = turn - (state.turn ?? turn)
  state.turn = turn
  const impulse = Math.max(
    -0.25,
    Math.min(0.25, Math.atan2(Math.sin(delta), Math.cos(delta))),
  )
  const steps = Math.max(1, Math.ceil(dt * 120))
  for (let i = 0; i < 4; i++) v[i] -= impulse * (i < 2 ? 0.11 : 0.18)
  for (let n = 0; n < steps; n++) {
    const h = dt / steps
    for (let i = 0; i < 4; i++) {
      const end = i >= 2
      const k =
        ((end ? 58 : 115) * (i % 2 ? 0.87 : 1.13)) / (0.8 + length * 0.4)
      v[i] += ((end ? x[i - 2] : 0) - x[i]) * k * h
      v[i] *= Math.exp(-(end ? 7 : 11) * h)
      const limit = end ? 0.031 : 0.015
      x[i] = Math.max(-limit, Math.min(limit, x[i] + v[i] * h))
    }
  }
  return x
}
