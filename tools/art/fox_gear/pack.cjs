// Bundle the review in a single HTML file. No web server or Godot project required.
const fs = require('node:fs')
const path = require('node:path')
const root = path.resolve(__dirname, '../../..')
const directory = path.join(root, 'standin_art/fox_gear')
const art = JSON.parse(fs.readFileSync(path.join(directory, 'attachments.json'), 'utf8'))
const output = process.argv[2]
if (!output || !output.endsWith('.html')) throw Error('Provide an output path ending in .html')

function embed(file) {
  return 'data:image/png;base64,' + fs.readFileSync(file).toString('base64')
}

const files = {}
for (const part of [
  ...art.poses,
  ...art.expressions,
  ...art.paws,
  ...art.tails,
  ...art.hats,
  art.fireball,
  ...art.paper,
]) {
  files[part.file] = embed(path.join(directory, part.file))
}
files.courtyard = embed(path.join(root, 'docs/art/references/courtyard.png'))

const template = fs.readFileSync(path.join(__dirname, 'preview.html'), 'utf8')
fs.writeFileSync(
  output,
  template.replace('ARTWORK_DATA', () => JSON.stringify({ art, files })),
)
