///|
fn chosen_schema(
  original : Map[String, Array[String]],
  systems : Array[String],
  codes : Array[String],
) -> Map[String, Array[String]] {
  let result : Map[String, Array[String]] = Map([])
  for system, schema in original {
    if !systems.is_empty() && !systems.contains(system) {
      continue
    }
    let selected = schema.filter(fn(code) {
      codes.is_empty() || codes.contains(code)
    })
    if !selected.is_empty() {
      result[system] = selected
    }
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

///|
/// Project schema groups while preserving all correction and unknown metadata.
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
        for record in schema_lines(system, codes) {
          result.push(record)
        }
      }
    } else if tag != "PRN / # OF OBS" &&
      tag != "# OF SATELLITES" &&
      tag != "TIME OF FIRST OBS" &&
      tag != "TIME OF LAST OBS" {
      if tag == "END OF HEADER" {
        for system, codes in selected {
          if !emitted.contains(system) {
            for record in schema_lines(system, codes) {
              result.push(record)
            }
          }
        }
      }
      result.push(line)
    }
  }
  result
}

///|
fn observation_time_header(
  time : EpochTime,
  system : String,
  tag : String,
) -> String {
  let body = StringBuilder()
  for part in [time.year, time.month, time.day, time.hour, time.minute] {
    let value = part.to_string()
    body.write_string(spaces(6 - value.length()) + value)
  }
  let fraction = (time.second_ticks % 10000000).to_string()
  let seconds = (time.second_ticks / 10000000).to_string() +
    "." +
    "0000000"[0:7 - fraction.length()].to_owned() +
    fraction
  body.write_string(
    spaces(13 - seconds.length()) + seconds + spaces(5) + system,
  )
  header_line(body.to_string(), tag)
}

///| Select observations in [start, end), optional constellation and code sets.

///|
/// Special events remain in order so receiver/site/header changes retain context.
pub fn ObservationFile::select(
  self : ObservationFile,
  start? : EpochTime,
  end? : EpochTime,
  systems~ : Array[String] = [],
  codes~ : Array[String] = [],
) -> ObservationFile raise RinexError {
  if start is Some(a) && end is Some(b) && a.compare(b) > 0 {
    raise Invalid("time window is reversed")
  }
  for system in systems {
    if !valid_system(system) {
      raise Invalid("unknown constellation selection")
    }
  }
  for code in codes {
    if !valid_code(code) {
      raise Invalid("invalid observation selection")
    }
  }
  let initial = chosen_schema(self.schemas, systems, codes)
  let mut future = self.schemas
  for epoch in self.epochs {
    if epoch.flag == 4 {
      future = schemas_from(epoch.records, future)
      for system, schema in chosen_schema(future, systems, codes) {
        if !initial.contains(system) {
          initial[system] = schema.copy()
        }
      }
    }
  }
  if initial.is_empty() {
    raise Invalid("selection has no observation schema")
  }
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
      epochs.push({ ..epoch, records, })
      continue
    }
    guard epoch.time is Some(time) else { raise Invalid("missing data epoch") }
    if (start is Some(lower) && time.compare(lower) < 0) ||
      (end is Some(upper) && time.compare(upper) >= 0) {
      continue
    }
    let satellites : Array[Satellite] = []
    for satellite in epoch.satellites {
      let system = cut(satellite.id, 0, 1)
      if !systems.is_empty() && !systems.contains(system) {
        continue
      }
      let selected_codes : Array[String] = []
      let values : Array[Observation] = []
      for index, code in satellite.codes {
        if codes.is_empty() || codes.contains(code) {
          selected_codes.push(code)
          values.push(satellite.observations[index])
        }
      }
      if !selected_codes.is_empty() {
        satellites.push({
          id: satellite.id,
          codes: selected_codes,
          observations: values,
        })
      }
    }
    epochs.push({ ..epoch, satellites, })
  }
  let projected = project_header(self.header, initial)
  let mut first : EpochTime? = None
  let mut last : EpochTime? = None
  for epoch in epochs {
    if epoch.flag > 1 || epoch.satellites.is_empty() {
      continue
    }
    if epoch.time is Some(time) {
      if first is None || (first is Some(prior) && time.compare(prior) < 0) {
        first = Some(time)
      }
      if last is None || (last is Some(prior) && time.compare(prior) > 0) {
        last = Some(time)
      }
    }
  }
  guard first is Some(first) && last is Some(last) else {
    raise Invalid("selection has no observation records")
  }
  let mut system = ""
  for line in self.header {
    if label(line) == "TIME OF FIRST OBS" {
      system = cut(line, 48, 3)
    }
  }
  let header : Array[String] = []
  for line in projected {
    if label(line) == "END OF HEADER" {
      header.push(observation_time_header(first, system, "TIME OF FIRST OBS"))
      header.push(observation_time_header(last, system, "TIME OF LAST OBS"))
    }
    header.push(line)
  }
  let document = { ..self, header, schemas: initial, epochs, }
  parse(document.write())
}
