///|
test "score a typeset part and compare with an improved layout" {
  let s = score([0, 0, 2200, 100, 0, 1700, 0, 600, 0, 0], 4, "single")
  guard @restturn.audit(s, [4, 8, 10]) is Ok(before) else { fail("audit") }
  assert_eq(before.cost.rushed, 2)
  assert_eq(before.cost.short_ms, 1700)
  guard @restturn.plan(s) is Ok(after) else { fail("plan") }
  assert_eq(after.cost.rushed, 0)
  assert_true(@restturn.audit(s, after.pages.map(p => p.last)) == Ok(after))
}

///|
test "invalid page ends cannot silently omit or split music" {
  let s = score([0, 0, 0, 0], 2, "left")
  for bad in [[], [2], [0, 2, 4], [1, 2, 2, 4], [2, 1, 4], [2, 5], [3, 4]] {
    assert_true(@restturn.audit(s, bad) is Err(_))
  }
  s.systems[0] = { height: 1, rest_ms: 0, rule: 1, }
  assert_true(@restturn.audit(s, [2, 4]) is Err(_))
  s.systems[0] = { height: 1, rest_ms: 0, rule: -1, }
  assert_true(@restturn.audit(s, [1, 2, 4]) is Err(_))
}

///|
test "optimized layouts round trip in all reading modes" {
  for mode in ["left", "right", "single"] {
    for n in 1..<=40 {
      let s = score(Array::makei(n, i => i * 271 % 2500), 5, mode)
      guard @restturn.plan(s) is Ok(p) else { fail("plan") }
      assert_true(@restturn.audit(s, p.pages.map(x => x.last)) == Ok(p))
    }
  }
}
