///|
test "tempo limit rounds down and lists tied bottlenecks" {
  let s = score([1000, 1800, 1000, 0], 1, "single")
  guard @restturn.tempo_limit(s, [1, 2, 3, 4], 101) is Ok(limit) else {
    fail("tempo")
  }
  assert_true(limit.max_bpm == Some(84))
  assert_eq(limit.limiting_ends, [1, 3])
}

///|
test "a spread or a final page requires no extra time" {
  let s = score([0, 1800, 0, 0], 1, "left")
  guard @restturn.tempo_limit(s, [1, 2, 3, 4], 80) is Ok(limit) else {
    fail("tempo")
  }
  assert_true(limit.max_bpm == Some(120))
  assert_eq(limit.limiting_ends, [2])
  guard @restturn.tempo_limit(score([0, 0], 1, "left"), [1, 2], 80) is Ok(open) else {
    fail("spread")
  }
  assert_true(open.max_bpm is None)
  assert_eq(open.limiting_ends.length(), 0)
}

///|
test "zero rest, invalid tempo and invalid page ends" {
  let s = score([0, 0], 1, "single")
  guard @restturn.tempo_limit(s, [1, 2], 120) is Ok(zero) else { fail("zero") }
  assert_true(zero.max_bpm == Some(0))
  assert_true(@restturn.tempo_limit(s, [1, 2], 0) is Err(_))
  assert_true(@restturn.tempo_limit(s, [1, 2], 1001) is Err(_))
  assert_true(@restturn.tempo_limit(s, [1], 90) is Err(_))
}
