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
