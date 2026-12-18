import { T, V, clamp, sin } from './mesh'
const smooth = T.MathUtils.smoothstep
// Projection along the forearm, independent of the current skeletal pose.
// Both the sleeve and skin cut use this longitudinal coordinate.
export function tailor(a, top, h) {
  const elbow = a.sex ? V(0.355, 1.208, 0.019) : V(0.313, 1.101, 0.025)
  const wrist = a.sex ? V(0.488, 1.082, 0.207) : V(0.424, 0.98, 0.161)
  const axis = wrist.clone().sub(elbow),
    length = axis.length()
  axis.normalize()
  const distance = (x, y, z) =>
    (Math.abs(x) - elbow.x) * axis.x +
    (y - elbow.y) * axis.y +
    (z - elbow.z) * axis.z
  const short = a.top === 1 || a.top === 3
  const hoodie = a.top === 2
  const geo = top.geometry
  if (!geo.attributes.tailoring)
    geo.setAttribute(
      'tailoring',
      new T.BufferAttribute(
        new Float32Array(geo.attributes.position.count * 3),
        3,
      ),
    )
  const attrib = geo.attributes.tailoring
  const cuffEnd = [
    1,
    0.0,
    1.04,
    0.0,
    1.08,
    1.08,
    a.sex ? 1.09 : 1.13,
    a.sex ? 1.09 : 1.13,
    1.04,
    1.08,
  ][a.top]
  const hemHeight =
    [0.514, 0.539, 0.484, 0.486, 0.475, 0.53, 0.514, 0.514, 0.516, 0.456][
      a.top
    ] + (a.sex && ![6, 7, 8, 5].includes(a.top) ? 0.018 : 0)
  const v = V()
  function drape(i, x, y, z, u, r) {
    const side = Math.sign(x),
      arm = smooth(r, 0.125, 0.17),
      d = distance(x, y, z),
      t = d / length
    const sleeve = arm * smooth(t, -0.6, -0.15)
    const hem = (u - hemHeight) * h
    const band = hoodie ? 0.058 : a.top === 0 ? 0.033 : 0.018
    let seam = hem - band,
      across = x,
      sideSeam = z - 0.029
    if (arm > 0.5) {
      seam = short
        ? (a.top === 1 ? -0.22 : -0.13) * length - d - 0.015
        : (cuffEnd - t) * length - (hoodie ? 0.055 : 0.031)
      across =
        (Math.abs(x) - elbow.x - axis.x * d) * 0.66 +
        (z - elbow.z - axis.z * d) * 0.75
      sideSeam = z - elbow.z - axis.z * d + 0.023
    }
    attrib.setXYZ(i, seam, across, sideSeam)
    const torso = 1 - arm
    if (hoodie) {
      // Fold the cowl onto the shoulders instead of extending above them.
      const hood = smooth(u, 0.815, 0.856) * (1 - smooth(z, 0.012, 0.09))
      x *= 1 - 0.13 * hood
      y -= 0.025 * hood * smooth(Math.abs(x), 0.055, 0.15)
      z += 0.007 * hood
      const middle = torso * (1 - smooth(u, 0.71, 0.805))
      z =
        0.025 +
        (z - 0.025) * (1 - middle * (0.084 + 0.044 * smooth(u, 0.54, 0.67)))
      x *= 1 - 0.026 * middle
    }
    const hemFit = torso * (1 - smooth(u, 0.523, 0.602))
    const expansion = a.top === 1 || a.top === 5
    if (expansion) y -= hemFit * 0.036
    const flare = (a.bottom === 0 ? 0.034 : 0) + (expansion ? 0.056 : 0)
    x *= 1 + hemFit * (flare - (hoodie ? 0.028 : 0.038))
    z += (z - 0.019) * hemFit * (expansion ? 0.27 : hoodie ? 0.083 : 0.075)
    // Broad diagonal compression folds, concentrated at the waist and elbows.
    const falloff =
      smooth(hem, band, band + 0.045) * (1 - smooth(u, 0.59, 0.72))
    const crease =
      sin(hem * 86 + 4 * x + sin(x * 21)) + 0.52 * sin(hem * 137 - 14 * x)
    const fold = torso * falloff * crease * (hoodie ? 0.0037 : 0.0026)
    z += fold * clamp((z - 0.026) * 9, -1, 1)
    x += fold * x * 3
    if (!short && sleeve > 0) {
      const radiusX = Math.abs(x) - elbow.x - axis.x * d
      const radiusY = y - elbow.y - axis.y * d
      const radiusZ = z - elbow.z - axis.z * d
      const roll =
        sin(d * 113 + radiusZ * 16) + 0.45 * sin(d * 187 + radiusX * 11)
      const loose = 1 - smooth(t, 0.54, 0.87)
      const width =
        sleeve *
        (loose * roll * 0.041 +
          (hoodie ? -0.083 : 0.018) +
          0.038 * smooth(t, 0.7, 0.9))
      // Stop the binding just before the hand flexes, for both rigs.
      const shorten =
        sleeve * smooth(t, 0.57, cuffEnd) * (cuffEnd - 0.947) * length
      x += side * (radiusX * width - axis.x * shorten)
      y += radiusY * width - axis.y * shorten
      z += radiusZ * width - axis.z * shorten
    }
    return v.set(x, y, z)
  }
  return { distance, drape, attrib, length }
}
