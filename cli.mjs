// Use a UTF-8 JSON file or pipe a score through stdin. Exit 2 on invalid input.
import {readFileSync} from 'node:fs'
import {solve} from './_build/js/release/build/web/web.js'
const args = process.argv.slice(2)
if (args.length > 1 || args[0] === '--help') {
  console.log('node cli.mjs [score.json|-]')
  console.log('Add ends to audit a printed layout or reference_bpm for a tempo limit.')
  process.exitCode = args.length > 1 ? 2 : 0
} else {
  try {
    const source = args.length && args[0] !== '-' ? args[0] : 0
    const text = readFileSync(source,'utf8').replace(/^\uFEFF/, '')
    const result = JSON.parse(solve(text))
    if (result.error) {
      console.error(result.error)
      process.exitCode = 2
    } else console.log(JSON.stringify(result,null,2))
  } catch (error) {
    console.error(error.message)
    process.exitCode = 2
  }
}
