///|
/// One indivisible staff system. Height uses integer layout units.
/// rule controls the boundary after this system (-1 keep together, 0 free, 1 break).
#derive(@json.FromJson, @json.ToJson, Eq)
pub(all) struct System {
  height : Int32
  rest_ms : Int32
  rule : Int32
}

///|
/// mode is "single", "right" (starts on a right page) or "left".
#derive(@json.FromJson, @json.ToJson, Eq)
pub(all) struct Score {
  capacity : Int32
  turn_ms : Int32
  mode : String
  systems : Array[System]
}

///|
/// Inclusive, one-based system indices. The final page never needs a turn.
#derive(@json.ToJson, Eq)
pub(all) struct Page {
  first : Int32
  last : Int32
  used : Int32
  turn : Bool
  short_ms : Int32
}

///|
/// The four fields are minimized in order. Whitespace is squared per page.
#derive(@json.ToJson, Eq)
pub(all) struct Cost {
  rushed : Int32
  short_ms : Int32
  pages : Int32
  whitespace : Int32
}

///|
#derive(@json.ToJson, Eq)
pub(all) struct Plan {
  pages : Array[Page]
  cost : Cost
}

///|
priv struct Step {
  cost : Cost
  prev : Int32
}

///|
fn better(a : Cost, b : Cost) -> Bool {
  if a.rushed != b.rushed {
    return a.rushed < b.rushed
  }
  if a.short_ms != b.short_ms {
    return a.short_ms < b.short_ms
  }
  if a.pages != b.pages {
    return a.pages < b.pages
  }
  a.whitespace < b.whitespace
}

///|
fn validate(s : Score) -> String? {
  if s.capacity < 1 || s.capacity > 64 {
    return Some("capacity must be 1..64")
  }
  if s.turn_ms < 1 || s.turn_ms > 60000 {
    return Some("turn_ms must be 1..60000")
  }
  if s.mode != "single" && s.mode != "right" && s.mode != "left" {
    return Some("mode must be single, right or left")
  }
  let n = s.systems.length()
  if n == 0 || n > 2048 {
    return Some("expected 1..2048 systems")
  }
  let mut group = 0
  for i in 0..<n {
    let x = s.systems[i]
    let id = i + 1
    if x.height < 1 || x.height > s.capacity {
      return Some("system \{id}: height outside page capacity")
    }
    if x.rest_ms < 0 || x.rest_ms > 60000 {
      return Some("system \{id}: rest_ms must be 0..60000")
    }
    if x.rule < -1 || x.rule > 1 {
      return Some("system \{id}: rule must be -1, 0 or 1")
    }
    if id == n && x.rule == -1 {
      return Some("last system cannot be joined to a following system")
    }
    group += x.height
    if group > s.capacity {
      return Some("joined group exceeds capacity at system \{id}")
    }
    if x.rule != -1 {
      group = 0
    }
  }
  None
}

///|
fn needs_turn(s : Score, end : Int32, parity : Int32) -> Bool {
  end < s.systems.length() &&
  (
    s.mode == "single" ||
    (s.mode == "right" && parity == 1) ||
    (s.mode == "left" && parity == 0)
  )
}

///|
/// Find a globally minimum cost layout. Each state stores the best prefix for
/// its page count parity. Future physical turns depend on that parity only.
pub fn plan(s : Score) -> Result[Plan, String] {
  if validate(s) is Some(reason) {
    return Err(reason)
  }
  let n = s.systems.length()
  let best : Array[Step?] = Array::make((n + 1) * 2, None)
  best[0] = Some({
    cost: { rushed: 0, short_ms: 0, pages: 0, whitespace: 0, },
    prev: -1,
  })
  for start in 0..<n {
    for parity in 0..<2 {
      let src = 2 * start + parity
      guard best[src] is Some(step) else { continue }
      let prior = step.cost
      let mut height = 0
      for i in start..<n {
        let x = s.systems[i]
        height += x.height
        if height > s.capacity {
          break
        }
        if x.rule == -1 {
          continue
        }
        let end = i + 1
        let turn = needs_turn(s, end, 1 - parity)
        let short = if turn { Int32::max(0, s.turn_ms - x.rest_ms) } else { 0 }
        let gap = s.capacity - height
        let cost : Cost = {
          rushed: prior.rushed + (if short > 0 { 1 } else { 0 }),
          short_ms: prior.short_ms + short,
          pages: prior.pages + 1,
          whitespace: prior.whitespace + gap * gap,
        }
        let dest = end * 2 + 1 - parity
        let take = match best[dest] {
          None => true
          Some(old) => better(cost, old.cost)
        }
        if take {
          best[dest] = Some({ cost, prev: src, })
        }
        if x.rule == 1 {
          break
        }
      }
    }
  }
  let even = 2 * n
  let mut cursor = match (best[even], best[even + 1]) {
    (Some(a), Some(b)) => if better(b.cost, a.cost) { even + 1 } else { even }
    (Some(_), None) => even
    (None, Some(_)) => even + 1
    _ => return Err("no legal layout")
  }
  guard best[cursor] is Some(winner) else { return Err("missing final state") }
  let pages : Array[Page] = []
  while cursor > 0 {
    guard best[cursor] is Some(step) else { return Err("missing prefix") }
    let last = cursor / 2
    let start = step.prev / 2
    let mut used = 0
    for i in start..<last {
      used += s.systems[i].height
    }
    let turn = needs_turn(s, last, cursor % 2)
    let short_ms = if turn {
      Int32::max(0, s.turn_ms - s.systems[last - 1].rest_ms)
    } else {
      0
    }
    pages.push({ first: start + 1, last, used, turn, short_ms, })
    cursor = step.prev
  }
  pages.rev_in_place()
  Ok({ pages, cost: winner.cost, })
}
