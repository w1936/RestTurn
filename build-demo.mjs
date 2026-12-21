// Inline the unmodified ES module via a data URL for offline use on file://.
import {readFileSync, writeFileSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
execFileSync('moon', ['build','--target','js','--release','--deny-warn'], {stdio:'inherit'})
const src = readFileSync('_build/js/release/build/web/web.js','base64')
const template = readFileSync('demo.template.html','utf8')
const example = JSON.parse(readFileSync('example.json','utf8'))
const page = template.replace('@@MODULE@@','data:text/javascript;base64,'+src)
  .replace('@@EXAMPLE@@',()=>JSON.stringify(example).replaceAll('<','\\u003c'))
writeFileSync('RestTurn.html',page)
console.log('Open RestTurn.html in a modern browser.')
