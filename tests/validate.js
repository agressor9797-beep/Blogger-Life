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
import { neutral, portraits, sculptor } from '../src/face.js'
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
