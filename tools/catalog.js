import * as T from 'three'
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js'
// Render one shared offline atlas from the same models as the editor.
window.renderCatalog = async () => {
  const r = new T.WebGLRenderer({
    antialias: true,
    alpha: true,
    preserveDrawingBuffer: true,
  })
  const side = 176
  r.setSize(side * 8, side * 6)
  r.setScissorTest(true)
  const loader = new GLTFLoader()
  const base = (await loader.loadAsync('female.glb')).scenes[1]
  const scene = new T.Scene()
  const light = new T.DirectionalLight(0xfff8ef, 1.03)
  light.position.set(-2, 4, 5)
  scene.add(light, new T.HemisphereLight(0xfffaff, 0xddddee, 0.77))
  let id = 0
  for (let [kind, n] of Object.entries({
    hair: 16,
    top: 10,
    pants: 10,
    shoe: 8,
  })) {
    for (let i = 0; i < n; i++, id++) {
      if (id === 4) continue
      let key = kind + i,
        root = base.getObjectByName(key)
          ? base
          : (await loader.loadAsync('f-' + key + '.glb')).scene
      let part = root.getObjectByName(key)
      root.traverse((o) => {
        if (o.isMesh) o.visible = o === part
      })
      scene.add(root)
      const m = part.material,
        isHair = kind === 'hair',
        shoe = kind === 'shoe'
      let angle = isHair
        ? [0, 1, 3, 8].includes(i)
          ? 2.23
          : -0.48
        : shoe
          ? -1.07
          : -0.24
      let box = new T.Box3().setFromBufferAttribute(
        part.geometry.attributes.position,
      )
      let target = box.getCenter(new T.Vector3())
      let size = box.getSize(new T.Vector3())
      if (shoe) {
        const pos = part.geometry.attributes.position
        const indices = Array.from(part.geometry.index.array)
        part.geometry.setIndex(
          indices.filter((_, k) => pos.getX(indices[k - (k % 3)]) > 0),
        )
        target.x = 0.17
        size.x = 0.14
      }
      let span = Math.max(size.y, size.x * 0.95, size.z) * 0.57
      if (shoe) span = 0.16
      if (i === 1 && isHair) {
        span = 0.239
        target.y = 1.42
      }
      if (i === 8 && isHair) {
        span = 0.205
        target.y = 1.44
      }
      const c = new T.OrthographicCamera(-span, span, span, -span, 0.01, 8)
      c.position
        .set(Math.sin(angle) * 3, shoe ? 1.1 : 0.48, Math.cos(angle) * 3)
        .add(target)
      c.lookAt(target)
      if (!shoe) {
        m.onBeforeCompile = (s) =>
          (s.fragmentShader = s.fragmentShader.replace(
            '#include <map_fragment>',
            `
 vec4 px=texture2D(map,vMapUv);
 float v=dot(px.rgb,vec3(.30,.58,.12));
 diffuseColor*=vec4(pow(v,.47)*${isHair ? 'vec3(1.3,.68,.43)' : 'vec3(.72,.91,1.19)'},px.a);`,
          ))
        m.customProgramCacheKey = () => kind
      }
      r.setScissor((id % 8) * side, (5 - Math.floor(id / 8)) * side, side, side)
      r.setViewport(
        (id % 8) * side,
        (5 - Math.floor(id / 8)) * side,
        side,
        side,
      )
      r.render(scene, c)
      scene.remove(root)
    }
  }
  return r.domElement.toDataURL('image/webp', 0.94)
}
