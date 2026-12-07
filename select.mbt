///|
fn chosen_schema(
  original : Map[String, Array[String]],
  systems : Array[String],
  codes : Array[String],
) -> Map[String, Array[String]] {
  let result : Map[String, Array[String]] = Map([])
  for system, schema in original {
    if !systems.is_empty() && !systems.contains(system) { continue }
    let selected = schema.filter(fn(code) { codes.is_empty() || codes.contains(code) })
    if !selected.is_empty() { result[system] = selected }
  }
  result
}

///|
fn schema_lines(system : String, codes : Array[String]) -> Array[String] {
  let result : Array[String] = []
  for offset = 0; offset < codes.length(); offset = offset + 13 {
    let body = StringBuilder()
    if offset == 0 {
      let count = codes.length().to_string()
      body.write_string(system + spaces(5 - count.length()) + count + " ")
    } else {
      body.write_string(spaces(7))
    }
    for index in offset..<@cmp.minimum(offset + 13, codes.length()) {
      body.write_string(codes[index] + " ")
    }
    result.push(header_line(body.to_string(), "SYS / # / OBS TYPES"))
  }
  result
}

///| Project schema groups while preserving all correction and unknown metadata.
fn project_header(
  header : Array[String],
  selected : Map[String, Array[String]],
) -> Array[String] {
  let result : Array[String] = []
  let emitted : Map[String, Bool] = Map([])
  for line in header {
    let tag = label(line)
    if tag == "SYS / # / OBS TYPES" {
      let system = cut(line, 0, 1)
      if selected.get(system) is Some(codes) && !emitted.contains(system) {
        emitted[system] = true
        for record in schema_lines(system, codes) { result.push(record) }
      }
    } else if tag != "PRN / # OF OBS" && tag != "# OF SATELLITES" &&
      tag != "TIME OF FIRST OBS" && tag != "TIME OF LAST OBS" {
      result.push(line)
    }
  }
  result
}

///| Select observations in [start, end), optional constellation and code sets.
///| Special events remain in order so receiver/site/header changes retain context.
pub fn ObservationFile::select(
  self : ObservationFile,
  start? : EpochTime,
  end? : EpochTime,
  systems? : Array[String] = [],
  codes? : Array[String] = [],
) -> ObservationFile raise RinexError {
  if start is Some(a) && end is Some(b) && a.compare(b) > 0 {
    raise Invalid("time window is reversed")
  }
  for system in systems {
    if !valid_system(system) { raise Invalid("unknown constellation selection") }
  }
  for code in codes {
    if !valid_code(code) { raise Invalid("invalid observation selection") }
  }
  let initial = chosen_schema(self.schemas, systems, codes)
  if initial.is_empty() { raise Invalid("selection has no observation schema") }
  let mut active = self.schemas
  let epochs : Array[Epoch] = []
  for epoch in self.epochs {
    if epoch.flag >= 2 && epoch.flag <= 5 {
      let records = if epoch.flag == 4 {
        active = schemas_from(epoch.records, active)
        project_header(epoch.records, chosen_schema(active, systems, codes))
      } else {
        epoch.records.copy()
      }
      epochs.push({ ..epoch, records })
      continue
    }
    guard epoch.time is Some(time) else { raise Invalid("missing data epoch") }
    if (start is Some(lower) && time.compare(lower) < 0) ||
      (end is Some(upper) && time.compare(upper) >= 0) { continue }
    let satellites : Array[Satellite] = []
    for satellite in epoch.satellites {
      let system = cut(satellite.id, 0, 1)
      if !systems.is_empty() && !systems.contains(system) { continue }
      let selected_codes : Array[String] = []
      let values : Array[Observation] = []
      for index, code in satellite.codes {
        if codes.is_empty() || codes.contains(code) {
          selected_codes.push(code)
          values.push(satellite.observations[index])
        }
      }
      if !selected_codes.is_empty() {
        satellites.push({ id: satellite.id, codes: selected_codes, observations: values })
      }
    }
    epochs.push({ ..epoch, satellites })
  }
  let header = project_header(self.header, initial)
  let document = { ..self, header, schemas: initial, epochs }
  parse(document.write())
}
