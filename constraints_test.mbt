///|
test "forced cuts and a pair that must stay together" {
  let s = score([0, 1200, 0, 0], 3, "single")
  s.systems[0] = { height: 1, rule: 1, rest_ms: 1400, }
  s.systems[1] = { height: 1, rule: -1, rest_ms: 1200, }
  s.systems[2] = { height: 2, rule: 0, rest_ms: 800, }
  guard @restturn.plan(s) is Ok(p) else { fail("no layout") }
  assert_eq(p.pages[0].last, 1)
  assert_eq(p.pages[1].used, 3)
  assert_eq(p.pages[1].last, 3)
  assert_eq(p.cost.short_ms, 400)
}

///|
test "detect impossible joins and out-of-range input" {
  let s = score([0, 0], 1, "left")
  s.systems[0] = { height: 1, rule: -1, rest_ms: 0, }
  assert_true(@restturn.plan(s) is Err(_))
  for
    bad in [
      score([], 1, "single"),
      score([0], 0, "left"),
      score([0], 65, "left"),
      score([0], 1, "other"),
      score([-1], 2, "single"),
      score([60001], 2, "single"),
    ] {
    assert_true(@restturn.plan(bad) is Err(_))
  }
  for rule in [-2, -1, 2] {
    let t = score([0], 1, "right")
    t.systems[0] = { height: 1, rule, rest_ms: 0, }
    assert_true(@restturn.plan(t) is Err(_))
  }
  assert_true(@restturn.plan({ ..s, turn_ms: 0, }) is Err(_))
  assert_true(@restturn.plan({ ..s, turn_ms: 60001, }) is Err(_))
  let y = score([0], 2, "single")
  y.systems[0] = { height: 0, rule: 0, rest_ms: 0, }
  assert_true(@restturn.plan(y) is Err(_))
}

///|
test "use balanced pages to decide otherwise equal layouts" {
  let s = score([1200, 1200, 1200, 1200, 0, 0], 4, "single")
  guard @restturn.plan(s) is Ok(p) else { fail("no layout") }
  assert_eq(p.cost.whitespace, 2)
  assert_eq(p.pages[0].last, 3)
}

///|
test "JSON bridge reports syntax, shape and constraint errors" {
  for bad in ["{", "[]", "null", "{}", "{\"mode\":1,\"mode\":2}"] {
    assert_true(@restturn.solve(bad).contains("error"))
  }
  let input =
    #|{"capacity":3,"mode":"single","turn_ms":1700,"systems":[{"height":2,"rest_ms":0,"rule":0}]}
  assert_true(@restturn.solve(input).contains("\"turn\":false"))
  let invalid =
    #|{"capacity":3,"mode":"single","turn_ms":1700,"systems":[{"height":4,"rest_ms":0,"rule":0}]}
  assert_true(@restturn.solve(invalid).contains("capacity"))
}

///|
test "largest supported score and maximum total shortfall" {
  let s = score(Array::make(2048, 0), 1, "single")
  guard @restturn.plan({ ..s, turn_ms: 60000, }) is Ok(p) else {
    fail("no layout")
  }
  assert_eq(p.cost.short_ms, 122820000)
  assert_eq(p.pages.length(), 2048)
  assert_true(@restturn.plan(score(Array::make(2049, 0), 1, "left")) is Err(_))
}
