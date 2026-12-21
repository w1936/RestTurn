///|
/// The maximum integer rehearsal tempo that accommodates all physical turns
/// for a fixed layout. None means that the layout needs no physical turns.
/// Some(0) means even one beat per minute is too fast for the supplied gap.
#derive(Eq, @json.ToJson)
pub(all) struct TempoLimit {
  max_bpm : Int32?
  limiting_ends : Array[Int32]
}

///|
/// Assumes the rest durations in s were measured at reference_bpm and scale
/// inversely with tempo. Keep the score and page breaks unchanged.
pub fn tempo_limit(
  s : Score,
  ends : Array[Int32],
  reference_bpm : Int32,
) -> Result[TempoLimit, String] {
  if reference_bpm < 1 || reference_bpm > 1000 {
    return Err("reference_bpm must be 1..1000")
  }
  let layout = match audit(s, ends) {
    Err(reason) => return Err(reason)
    Ok(layout) => layout
  }
  let mut tightest = 60001
  for page in layout.pages {
    if page.turn {
      tightest = Int32::min(tightest, s.systems[page.last - 1].rest_ms)
    }
  }
  if tightest == 60001 {
    return Ok({ max_bpm: None, limiting_ends: [], })
  }
  let limiting_ends = []
  for page in layout.pages {
    if page.turn && s.systems[page.last - 1].rest_ms == tightest {
      limiting_ends.push(page.last)
    }
  }
  Ok({ max_bpm: Some(tightest * reference_bpm / s.turn_ms), limiting_ends, })
}
