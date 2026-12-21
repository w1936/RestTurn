///|
/// Re-score an existing layout without moving any systems. Supply every
/// inclusive end index, including the last system, in strictly increasing order.
pub fn audit(s : Score, ends : Array[Int32]) -> Result[Plan, String] {
  if validate(s) is Some(reason) {
    return Err(reason)
  }
  let n = s.systems.length()
  let mut start = 0
  let mut rushed = 0
  let mut total = 0
  let mut space = 0
  let pages : Array[Page] = []
  for last in ends {
    if last <= start || last > n {
      return Err("invalid page end \{last}")
    }
    let mut used = 0
    for i in start..<last {
      let row = s.systems[i]
      used += row.height
      if used > s.capacity {
        return Err("page overflows at system \{i + 1}")
      }
      if i + 1 < last && row.rule == 1 {
        return Err("missing required break at system \{i + 1}")
      }
    }
    let edge = s.systems[last - 1]
    if edge.rule == -1 {
      return Err("forbidden break at system \{last}")
    }
    let turn = needs_turn(s, last, (pages.length() + 1) % 2)
    let short_ms = if turn {
      Int32::max(0, s.turn_ms - edge.rest_ms)
    } else {
      0
    }
    let free = s.capacity - used
    space += free * free
    if short_ms > 0 {
      rushed += 1
    }
    total += short_ms
    pages.push({ first: start + 1, last, turn, used, short_ms, })
    start = last
  }
  if start != n {
    return Err("missing final system \{n}")
  }
  Ok({
    pages,
    cost: { rushed, short_ms: total, pages: pages.length(), whitespace: space, },
  })
}
