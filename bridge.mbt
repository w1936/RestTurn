///|
/// JSON boundary for JavaScript, including controlled failures on invalid input.
pub fn solve(text : String) -> String {
  let data = @json.parse(text[:], reject_duplicate_keys=true) catch {
    _ => return "{\"error\":\"invalid score JSON\"}"
  }
  let score : Score = @json.from_json(data) catch {
    _ => return "{\"error\":\"invalid score JSON\"}"
  }
  guard data is Object(fields) else { return "{\"error\":\"expected object\"}" }
  let result = match fields.get("ends") {
    None => plan(score)
    Some(value) => {
      let ends : Array[Int32] = @json.from_json(value) catch {
        _ => return "{\"error\":\"invalid ends\"}"
      }
      audit(score, ends)
    }
  }
  match result {
    Err(reason) => {
      let message : Json = { "error": @json.to_json(reason) }
      message.stringify()
    }
    Ok(answer) => {
      let out = @json.to_json(answer)
      if fields.get("reference_bpm") is Some(value) {
        let bpm : Int32 = @json.from_json(value) catch {
          _ => return "{\"error\":\"invalid reference_bpm\"}"
        }
        match tempo_limit(score, answer.pages.map(p => p.last), bpm) {
          Ok(limit) =>
            if out is Object(obj) {
              obj["tempo"] = @json.to_json(limit)
            }
          Err(reason) =>
            return Json::object({ "error": @json.to_json(reason) }).stringify()
        }
      }
      out.stringify()
    }
  }
}
