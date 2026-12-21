///|
/// JSON boundary for JavaScript, including controlled failures on invalid input.
pub fn solve(text : String) -> String {
  let score : Score = @json.from_json(
    @json.parse(text[:], reject_duplicate_keys=true),
  ) catch {
    _ => return "{\"error\":\"invalid score JSON\"}"
  }
  match plan(score) {
    Err(reason) => {
      let message : Json = { "error": @json.to_json(reason) }
      message.stringify()
    }
    Ok(answer) => @json.to_json(answer).stringify()
  }
}
