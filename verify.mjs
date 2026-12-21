// Independent test oracle. Enumerate each legal set of page boundaries and
// compare its best objective to the compiled MoonBit implementation.
import { readFileSync } from 'node:fs'
import assert from 'node:assert/strict'
import {spawnSync} from 'node:child_process'
import { solve } from './_build/js/release/build/web/web.js'
const run = score => JSON.parse(solve(JSON.stringify(score)))
const example = JSON.parse(readFileSync('example.json', 'utf8'))
assert.deepEqual(run(example).pages.map(p => p.last), [3, 6, 10])
const printed = JSON.parse(readFileSync('printed.json', 'utf8'))
const fixed = run(printed)
assert.deepEqual(fixed.tempo, {max_bpm:6, limiting_ends:[4]})
assert.equal(fixed.cost.short_ms, 2300)
assert.deepEqual(run({...example,reference_bpm:90}).tempo, {max_bpm:102,limiting_ends:[6]})
for (const extra of [{ends:null}, {ends:[4,8]}, {reference_bpm:0}, {reference_bpm:'90'}]) {
  assert.ok(run({...example,...extra}).error)
}
const pipe = input => spawnSync(process.execPath,['cli.mjs','-'],{input, encoding:'utf8'})
assert.deepEqual(JSON.parse(pipe(JSON.stringify(printed)).stdout), fixed)
assert.equal(pipe('bad input').status, 2)
assert.equal(pipe('bad input').stdout, '')
const costKey = c => [c.rushed, c.short_ms, c.pages, c.whitespace]
function precedes(x, y) {
  for (let i = 0; i < x.length; i++) if (x[i] !== y[i]) return x[i] < y[i]
  return false
}
function inspect(score, mask) {
  const {systems, capacity, mode, turn_ms} = score
  const pages = [], cost = [0, 0, 0, 0]
  let used = 0, first = 1
  let side = mode
  for (let i = 0; i < systems.length; i++) {
    const {height, rest_ms, rule} = systems[i]
    used += height
    const final = i + 1 === systems.length
    const cut = final || !!(mask & (1 << i))
    if (used > capacity || (cut && rule < 0) || (!cut && rule > 0)) return null
    if (!cut) continue
    const turn = !final && side !== 'left'
    const short_ms = turn ? Math.max(0, turn_ms - rest_ms) : 0
    pages.push({first, last: i + 1, used, turn, short_ms})
    if (side !== 'single') side = side === 'left' ? 'right' : 'left'
    if (short_ms > 0) cost[0]++
    cost[1] += short_ms
    cost[2]++
    cost[3] += (capacity - used) ** 2
    first = i + 2
    used = 0
  }
  return {pages, cost}
}
let seed = 9317
function next(n) {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0
  return (seed >>> 8) % n
}
let count = 0, rejected = 0
for (let n = 1; n <= 9; n++) {
  for (let sample = 0; sample < 80; sample++) {
    const capacity = 1 + next(6)
    const systems = Array.from({length:n}, (_, i) => ({
      height: 1 + next(Math.min(capacity, 3)),
      rest_ms: next(6) * 400,
      rule: i === n - 1 ? 0 : [-1, 0, 0, 0, 1][next(5)]
    }))
    for (const mode of ['single', 'left', 'right']) {
      const input = {systems, capacity, mode, turn_ms: 1200}
      let optimum = null
      for (let mask = 0; mask < (1 << (n - 1)); mask++) {
        const candidate = inspect(input, mask)
        if (candidate && (!optimum || precedes(candidate.cost, optimum))) optimum = candidate.cost
      }
      const actual = run(input)
      if (!optimum) { assert.ok(actual.error); rejected++ }
      else {
        assert.deepEqual(costKey(actual.cost), optimum, JSON.stringify(input))
        const mask = actual.pages.reduce((m,p) => m | (1 << (p.last - 1)), 0)
        assert.deepEqual(actual.pages, inspect(input, mask).pages)
      }
      count++
    }
  }
}
console.log(count + ' scores checked against exhaustive search, including ' + rejected + ' infeasible inputs.')

