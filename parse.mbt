///| Parse uncompressed ASCII RINEX 3.00–3.04 observation data.

///|
/// Values remain in their stored convention. Scale/phase/clock metadata is retained.
pub fn parse(input : String) -> ObservationFile raise RinexError {
  if input.length() > 32000000 {
    raise Invalid("input exceeds 32 million characters")
  }
  if !input
    .iter()
    .all(fn(c) { c == '\r' || c == '\n' || (c >= ' ' && c <= '~') }) {
    raise Invalid("RINEX input must be printable ASCII")
  }
  let lines : Array[String] = input
    .split("\n")
    .map(fn(s) { s.trim_end(chars="\r").to_owned() })
    .collect()
  if lines.length() > 200000 {
    raise Invalid("input exceeds 200000 lines")
  }
  let header : Array[String] = []
  let mut position = 0
  let mut ended = false
  while position < lines.length() {
    let line = lines[position]
    position += 1
    header.push(line)
    if label(line) == "END OF HEADER" {
      ended = true
      break
    }
    if header.length() > 4096 {
      raise Invalid("header limit")
    }
  }
  if !ended ||
    label(header[0]) != "RINEX VERSION / TYPE" ||
    cut(header[0], 20, 1) != "O" {
    raise Invalid("expected observation header")
  }
  let version = cut(header[0], 0, 9).trim().to_owned()
  if !["3.00", "3.01", "3.02", "3.03", "3.04"].contains(version) {
    raise Invalid("supported observation versions are 3.00 through 3.04")
  }
  let initial = schemas_from(header, Map([]))
  if initial.is_empty() {
    raise Invalid("missing observation schemas")
  }
  let mut active = initial
  let epochs : Array[Epoch] = []
  let mut fields = 0
  while position < lines.length() {
    let line = lines[position]
    position += 1
    if line.trim().is_empty() {
      continue
    }
    if !line.has_prefix("> ") || line.length() < 35 {
      raise Invalid("expected epoch at physical line " + position.to_string())
    }
    let flag = integer(cut(line, 31, 1))
    let count = integer(cut(line, 32, 3))
    if flag < 0 || flag > 6 || count < 0 || count > 999 {
      raise Invalid("invalid epoch flag or record count")
    }
    let calendar = cut(line, 2, 27)
    let time = if calendar.trim().is_empty() {
      if flag == 0 || flag == 1 || flag == 6 {
        raise Invalid("missing observation epoch")
      }
      None
    } else {
      Some(parse_time(calendar))
    }
    let clock = cut(line, 41, 15).trim().to_owned()
    let clock_offset = if clock.is_empty() {
      None
    } else {
      Some(decimal(clock))
    }
    let satellites : Array[Satellite] = []
    let records : Array[String] = []
    let seen : Map[String, Bool] = Map([])
    for _ in 0..<count {
      if position >= lines.length() {
        raise Invalid("truncated epoch")
      }
      let raw = lines[position]
      position += 1
      if flag >= 2 && flag <= 5 {
        if raw.has_prefix(">") {
          raise Invalid("special event record count mismatch")
        }
        records.push(raw)
        continue
      }
      let id = satellite_id(raw)
      if seen.contains(id) {
        raise Invalid("duplicate satellite in epoch")
      }
      seen[id] = true
      let system = cut(id, 0, 1)
      guard active.get(system) is Some(codes) else {
        raise Invalid("satellite has no schema")
      }
      let data = cut(raw, 3, raw.length())
      if data.length() > 16 * codes.length() &&
        !cut(data, 16 * codes.length(), data.length()).trim().is_empty() {
        raise Invalid("satellite has extra observation fields")
      }
      let observations : Array[Observation] = []
      for i in 0..<codes.length() {
        observations.push(parse_observation(cut(data, i * 16, 16)))
      }
      fields += codes.length()
      if fields > 2000000 {
        raise Invalid("observation field budget exceeded")
      }
      satellites.push({ id, codes: codes.copy(), observations, })
    }
    if flag == 4 {
      active = schemas_from(records, active)
    }
    epochs.push({ time, flag, clock_offset, satellites, records, line, })
  }
  { version, header, schemas: initial, epochs, }
}
