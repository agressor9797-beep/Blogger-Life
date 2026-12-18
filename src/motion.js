import { T, V, clamp, sin } from './mesh'

// Analytic two-link arm, in clavicle space. The elbow pole keeps the hand
// outside the torso as the wrist approaches the temple or collar.
const dir = V(),
  elbow = V(),
  fore = V(),
  rot = new T.Quaternion(),
  lower = new T.Quaternion()
export function gesture(b, side, t, sex, hair, hip) {
  const duration = hip ? 6 : 2.25
  const wave = clamp(Math.min(t / 0.83, (duration - t) / 0.83), 0, 1)
  if (!wave) return
  const blend = wave * wave * (3 - 2 * wave)
  const up = b['upperarm' + side],
    lo = b['lowerarm' + side],
    hand = b['hand' + side]
  const s = side === '_l' ? 1 : -1
  const a = lo.position.length(),
    c = hand.position.length()
  const stroke = sin((t - 0.86) * 4)
  if (hip) {
    const ease = (hip.waist - 50) * 0.00031 + (hip.weight - 38) * 0.00032
    dir.set(s * (0.043 + ease), -0.306 + 0.006 * sin(t * 2), 0.093 + ease * 0.4)
  } else if (hair)
    dir.set(-s * 0.027, 0.138 - 0.028 * stroke, 0.115 - 0.043 * stroke)
  else dir.set(-s * 0.054, -0.203 - 0.027 * stroke, 0.225)
  dir.multiplyScalar(sex ? 1.12 : 1)
  const d = dir.length(),
    l = (d * d + a * a - c * c) / (2 * d)
  dir.normalize()
  elbow.set(s * 0.95, hair ? -0.84 : -0.57, hip ? -0.3 : 0.82)
  elbow
    .addScaledVector(dir, -elbow.dot(dir))
    .setLength(Math.sqrt(Math.max(0, a * a - l * l)))
    .addScaledVector(dir, l)
  fore.copy(dir).multiplyScalar(d).sub(elbow)
  rot.setFromUnitVectors(lo.position.clone().normalize(), elbow.normalize())
  lower.setFromUnitVectors(
    hand.position.clone().normalize(),
    fore.normalize().applyQuaternion(rot.clone().invert()),
  )
  up.quaternion.slerp(rot, blend)
  lo.quaternion.slerp(lower, blend)
  // Aim the fingers along the hair, collar or hip.
  const point = hip
    ? V(-s * 0.52, -0.76, 0.48)
    : hair
      ? V(-s * 0.24, 0.72, -0.63)
      : V(-s * 0.8, 0.43, -0.22)
  point
    .normalize()
    .applyQuaternion(rot.invert())
    .applyQuaternion(lower.invert())
  hand.quaternion.slerp(
    rot.setFromUnitVectors(
      b['middle_01' + side].position.clone().normalize(),
      point,
    ),
    blend,
  )
}
