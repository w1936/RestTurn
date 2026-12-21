///|
fn score(
  rests : Array[Int32],
  capacity : Int32,
  mode : String,
) -> @restturn.Score {
  {
    systems: rests.map(fn(rest_ms) { { height: 1, rest_ms, rule: 0, } }),
    capacity,
    mode,
    turn_ms: 1200,
  }
}

///|
test "move an early break to avoid a rushed turn" {
  let s = score([0, 1800, 0, 0, 0], 3, "single")
  guard @restturn.plan(s) is Ok(p) else { fail("no layout") }
  assert_eq(p.pages[0].last, 2)
  assert_eq(p.cost.rushed, 0)
  assert_eq(p.cost.pages, 2)
  assert_false(p.pages[1].turn)
}

///|
test "the first page side changes physical turns" {
  for mode in ["right", "left", "single"] {
    guard @restturn.plan(score([0, 0, 0, 0], 1, mode)) is Ok(p) else {
      fail("no layout")
    }
    assert_eq(
      p.cost.rushed,
      if mode == "single" {
        3
      } else if mode == "right" {
        2
      } else {
        1
      },
    )
    assert_eq(p.pages[0].turn, mode != "left")
    assert_false(p.pages[3].turn)
  }
}

///|
test "exact threshold and impossible turns" {
  guard @restturn.plan(score([1200, 500, 0], 1, "single")) is Ok(p) else {
    fail("no layout")
  }
  assert_eq(p.cost.rushed, 1)
  assert_eq(p.cost.short_ms, 700)
  assert_eq(p.pages[1].short_ms, 700)
}
