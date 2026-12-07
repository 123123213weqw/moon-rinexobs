///|
/// Export observation data, retaining source numeric spellings and header records.
pub fn ObservationFile::write(
  self : ObservationFile,
) -> String raise RinexError {
  let out : Array[String] = self.header.copy()
  let mut active = schemas_from(self.header, Map([]))
  for epoch in self.epochs {
    let count = if epoch.flag >= 2 && epoch.flag <= 5 {
      epoch.records.length()
    } else {
      epoch.satellites.length()
    }
    if count > 999 {
      raise Invalid("epoch count exceeds field width")
    }
    let count = count.to_string()
    out.push(
      cut(epoch.line, 0, 32) +
      spaces(3 - count.length()) +
      count +
      cut(epoch.line, 35, epoch.line.length()),
    )
    if epoch.flag >= 2 && epoch.flag <= 5 {
      for record in epoch.records {
        out.push(record)
      }
      if epoch.flag == 4 {
        active = schemas_from(epoch.records, active)
      }
    } else {
      for satellite in epoch.satellites {
        let system = cut(satellite.id, 0, 1)
        guard active.get(system) is Some(codes) else {
          raise Invalid("missing export schema")
        }
        if codes != satellite.codes ||
          codes.length() != satellite.observations.length() {
          raise Invalid("export observations do not match schema")
        }
        let line = StringBuilder()
        line.write_string(satellite.id)
        for value in satellite.observations {
          line.write_string(value.raw)
        }
        out.push(line.to_string())
      }
    }
  }
  let result = out.join("\n") + "\n"
  ignore(parse(result))
  result
}
