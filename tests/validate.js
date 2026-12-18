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
