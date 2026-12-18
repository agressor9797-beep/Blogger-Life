import { Quaternion, Vector3 } from 'three'

const ankle = new Vector3(),
  reach = new Vector3(),
  hip = new Vector3()
const inverse = new Quaternion(),
  twist = new Quaternion()
const up = new Vector3(0, 1, 0),
  lateral = new Vector3(1, 0, 0)

// The editor elongates only the thigh's local Y axis. Solve in that
// scaled space so that neither foot drifts when the pelvis moves.
function lengthAt(knee, foot, scale, angle) {
  reach.copy(foot.position).applyAxisAngle(lateral, angle)
  return reach.add(knee.position).multiply(scale).length()
}

export function plantFeet(b, spread = 0) {
  const pelvis = b.pelvis
  inverse.copy(pelvis.quaternion).invert()
  for (const s of [1, -1]) {
    const side = s > 0 ? '_l' : '_r'
    const thigh = b['thigh' + side],
      knee = b['calf' + side],
      foot = b['foot' + side]
    const support = s > 0
    hip.copy(thigh.position).applyQuaternion(pelvis.quaternion)
    ankle.set(
      s * ((support ? 0.071 : 0.044) + spread),
      0.068,
      support ? 0.015 : 0.138,
    )
    ankle.x -= pelvis.position.x + hip.x
    ankle.z -= pelvis.position.z + hip.z
    if (support) {
      const length = lengthAt(knee, foot, thigh.scale, 0.055)
      pelvis.position.y =
        ankle.y -
        hip.y +
        Math.sqrt(Math.max(0, length * length - ankle.x ** 2 - ankle.z ** 2))
    }
    ankle.y -= pelvis.position.y + hip.y
    ankle.applyQuaternion(inverse)
    const distance = ankle.length()
    let low = 0,
      high = 1.1
    for (let i = 0; i < 14; i++) {
      const mid = (low + high) * 0.5
      if (lengthAt(knee, foot, thigh.scale, mid) > distance) low = mid
      else high = mid
    }
    const bend = (low + high) * 0.5
    lengthAt(knee, foot, thigh.scale, bend)
    knee.rotation.set(bend, 0, 0)
    thigh.quaternion.setFromUnitVectors(reach.normalize(), ankle.normalize())
    twist.setFromAxisAngle(ankle, support ? 0.065 : 0.32)
    thigh.quaternion.premultiply(twist)
    foot.quaternion
      .copy(pelvis.quaternion)
      .multiply(thigh.quaternion)
      .multiply(knee.quaternion)
      .invert()
    foot.quaternion.multiply(
      twist.setFromAxisAngle(up, support ? 0.115 : -0.115),
    )
  }
}
