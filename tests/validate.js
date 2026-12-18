import { readFileSync } from 'node:fs'
import { validateBytes } from 'gltf-validator'
import assert from 'node:assert/strict'
for (let name of ['female', 'male']) {
  const data = readFileSync('www/' + name + '.glb')
  const { issues } = await validateBytes(new Uint8Array(data), {
    maxIssues: 200,
  })
  const json = JSON.parse(data.toString('utf8', 20, 20 + data.readUInt32LE(12)))
  const targets = json.meshes.find((m) => m.name === 'skin').extras.targetNames
  console.log(
    name,
    issues.numErrors,
    'errors',
    issues.numWarnings,
    'warnings',
    json.skins[0].joints.length,
    'joints',
    targets,
  )
  assert.equal(
    issues.numErrors + issues.numWarnings,
    0,
    JSON.stringify(issues.messages.slice(0, 4)),
  )
  assert.equal(json.skins[0].joints.length, 53)
  for (const key of [
    'blink',
    'smile',
    'brow',
    'face',
    'eyeSize',
    'nose',
    'lips',
    'chin',
    'weight',
    'muscle',
  ])
    assert(targets.includes(key))
}
for (const sex of ['f', 'm']) {
  for (const [kind, start, end] of [
    ['hair', 5, 16],
    ['top', 3, 10],
    ['pants', 3, 10],
    ['shoe', 3, 8],
  ]) {
    for (let i = start; i < end; i++) {
      const file = 'www/' + sex + '-' + kind + i + '.glb'
      const data = readFileSync(file)
      const { issues } = await validateBytes(new Uint8Array(data))
      assert.equal(
        issues.numErrors + issues.numWarnings,
        0,
        file + JSON.stringify(issues.messages.slice(0, 3)),
      )
      const json = JSON.parse(
        data.toString('utf8', 20, 20 + data.readUInt32LE(12)),
      )
      assert.equal(json.skins[0].joints.length, 53)
      assert.equal(json.meshes[0].name, kind + i)
      assert(json.images.length)
    }
  }
}
console.log('Validated 60 wardrobe pieces')
const maps = new Set()
for (const sex of ['f', 'm']) {
  for (const [kind, count] of Object.entries({
    skin: 1,
    hair: 16,
    top: 10,
    pants: 10,
    shoe: 8,
  })) {
    for (let i = 0; i < count; i++) {
      if (kind === 'hair' && i === 4) continue
      const k = kind === 'skin' ? kind : kind + i
      const name =
        (['skin', 'pants1', 'shoe1'].includes(k) ? sex + '-' : '') + k
      maps.add(name + '-pbr.webp')
      if (kind === 'shoe' || ['hair1', 'hair8', 'hair15'].includes(k))
        maps.add(name + '-hd.webp')
    }
  }
}
for (const file of maps) {
  const blob = readFileSync('www/' + file)
  assert.equal(blob.toString('ascii', 8, 12), 'WEBP', file)
  assert.equal(blob.readUInt32LE(4) + 8, blob.length, file)
}
console.log('Verified', maps.size, 'PBR and detail texture containers')

import { BufferGeometry, BufferAttribute } from 'three'
import { neutral, portraits, sculptor, studioContour } from '../src/face.js'
for (const [sex, name] of ['female', 'male'].entries()) {
  const data = readFileSync('www/' + name + '.glb')
  const end = 20 + data.readUInt32LE(12)
  const json = JSON.parse(data.toString('utf8', 20, end))
  const parts = {}
  for (const mesh of json.meshes.filter((m) =>
    ['skin', 'eyes', 'lashes', 'brows'].includes(m.name),
  )) {
    const geometry = new BufferGeometry()
    for (const attr of ['POSITION', 'NORMAL']) {
      const a = json.accessors[mesh.primitives[0].attributes[attr]]
      const view = json.bufferViews[a.bufferView]
      const offset = end + 8 + (view.byteOffset || 0) + (a.byteOffset || 0)
      const array = new Float32Array(
        data.buffer,
        data.byteOffset + offset,
        a.count * 3,
      )
      geometry.setAttribute(
        attr.toLowerCase(),
        new BufferAttribute(array.slice(), 3),
      )
    }
    parts[mesh.name] = { geometry }
  }
  const normals = parts.skin.geometry.attributes.normal.array
  const original = normals.slice()
  const apply = sculptor(parts, sex)
  const { position, faceRest } = parts.skin.geometry.attributes
  for (const key in neutral) {
    apply({ ...neutral, [key]: 100 })
    assert.notDeepEqual(position.array, faceRest.array, key)
  }
  const results = new Set()
  for (const preset of portraits) {
    apply(preset)
    assert(normals.every(Number.isFinite))
    assert.notDeepEqual(normals, original)
    assert(position.array.every(Number.isFinite))
    results.add(Buffer.from(position.array.buffer).toString('base64'))
  }
  assert.equal(results.size, 20)
  apply(neutral)
  assert.deepEqual(normals, original)
  assert.deepEqual(position.array, faceRest.array)
  console.log(name, '20 distinct portraits, neutral restored')
}

import { expressionAt } from '../src/expression.js'
for (const fps of [20, 60]) {
  const state = { yaw: 0, smile: 0, brow: 0, lid: 0 }
  const look = { x: 0, y: 0 }
  let peak = 0
  for (let frame = 0; frame < 13 * fps; frame++) {
    const t = frame / fps
    const yaw = state.yaw
    const lid = expressionAt(state, look, t, 1 / fps, 0, true, t)
    assert(lid >= -0.1 && lid <= 1)
    assert(Math.abs(state.yaw - yaw) < 0.02)
    assert(Math.abs(look.x) < 0.032 && Math.abs(look.y) < 0.012)
    if (t < 2) peak = Math.max(peak, lid)
  }
  assert(peak > 0.9)
  for (const mood of [2, 1, 3]) {
    for (let i = 0; i < fps; i++)
      expressionAt(state, look, i / fps, 1 / fps, mood, true, 0)
    if (mood === 2) assert(state.smile > 0.3 && state.smile < 0.36)
    if (mood === 1) assert(state.smile < 0.08)
    if (mood === 3) assert(state.brow > 0.39 && state.smile < 0.02)
  }
}

for (const style of [0, 0.5, 0.95, 1]) {
  const keys = Object.keys(neutral)
  let previous
  for (let value = 0; value <= 100; value++) {
    const contour = Object.fromEntries(keys.map((key) => [key, value]))
    studioContour(contour, style)
    for (const key of keys) {
      if (previous) assert(contour[key] > previous[key], key)
      if (value === 0 || value === 100) assert.equal(contour[key], value, key)
    }
    previous = contour
  }
}

import { Bone, Vector3 } from 'three'
import { plantFeet } from '../src/stance.js'
{
  const file = readFileSync('www/female.glb')
  const { nodes } = JSON.parse(
    file.toString('utf8', 20, 20 + file.readUInt32LE(12)),
  )
  const b = {}
  function joint(name, parent) {
    const bone = (b[name] = new Bone())
    bone.position.fromArray(nodes.find((n) => n.name === name).translation)
    parent?.add(bone)
    return bone
  }
  joint('pelvis')
  for (const side of ['_l', '_r']) {
    const thigh = joint('thigh' + side, b.pelvis)
    joint('foot' + side, joint('calf' + side, thigh))
  }
  const pos = new Vector3()
  for (const length of [1, 1.095, 1.19])
    for (const spread of [0, 0.0186]) {
      const anchors = {}
      for (let frame = 0; frame < 540; frame++) {
        const t = frame / 30,
          shift = Math.sin(t * 1.21)
        b.pelvis.position.x = 0.054 + 0.011 * Math.sin(t * 0.71)
        b.pelvis.rotation.set(0, 0.034 * shift + 0.1, 0.022 * shift + 0.085)
        for (const side of ['_l', '_r']) b['thigh' + side].scale.y = length
        plantFeet(b, spread)
        for (const side of ['_l', '_r']) {
          const knee = b['calf' + side].rotation.x
          assert(knee > 0 && knee < 0.65)
          b['foot' + side].getWorldPosition(pos)
          anchors[side] ??= pos.clone()
          assert(Math.abs(pos.y - 0.068) < 0.0001)
          assert(pos.distanceTo(anchors[side]) < 0.0001)
        }
      }
    }
  console.log('Checked planted ankles over six 18-second cycles')
}

import { stepHair } from '../src/hair-motion.js'
for (const fps of [15, 30, 60]) {
  for (const length of [0, 1]) {
    const state = {}
    const x = stepHair(state, 0, 1 / fps, length)
    for (let frame = 1; frame <= fps * 3; frame++) {
      stepHair(state, Math.min(0.95, (frame * 4) / fps), 1 / fps, length)
      assert(x.every((v) => Number.isFinite(v) && Math.abs(v) <= 0.0311))
      if (frame === Math.floor(0.2 * fps)) {
        assert(x[0] < 0 && x[2] < x[0])
        assert.notEqual(x[0], x[1])
      }
    }
    assert(x.every((v) => Math.abs(v) < 0.0001))
  }
}

import { hairGeometry } from '../src/hairline.js'
{
  const geo = hairGeometry(3, 8)
  const { position, skinWeight, skinIndex, strandAxis } = geo.attributes
  for (const attr of Object.values(geo.attributes)) {
    assert.equal(attr.count, position.count)
    assert(attr.array.every(Number.isFinite))
  }
  assert(geo.index.array.every((i) => i < position.count))
  for (let i = 0; i < position.count; i++) {
    assert(Math.abs(skinWeight.getX(i) + skinWeight.getY(i) - 1) < 1e-6)
    assert.equal(skinIndex.getX(i), 3)
    assert.equal(skinIndex.getY(i), 8)
    assert(
      Math.abs(new Vector3().fromBufferAttribute(strandAxis, i).length() - 1) <
        1e-5,
    )
  }
  // Both panels must meet at every root even with asymmetric grooves.
  const { uv, strandInfo } = geo.attributes
  const roots = new Map()
  for (let i = 0; i < position.count; i++) {
    if (uv.getY(i) !== 0 || strandInfo.getZ(i) !== 0) continue
    const key = [strandInfo.getY(i), uv.getX(i)].join()
    const point = new Vector3().fromBufferAttribute(position, i)
    if (roots.has(key)) {
      assert(point.distanceTo(roots.get(key)) < 1e-6)
      roots.delete(key)
    } else roots.set(key, point)
  }
  assert.equal(roots.size, 0)
  console.log(
    'Long hair:',
    position.count,
    'vertices,',
    geo.index.count / 3,
    'triangles',
  )
}
