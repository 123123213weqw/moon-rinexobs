///|
fn indicator(
  field : String,
  offset : Int32,
  maximum : Int32,
) -> Int32? raise RinexError {
  let text = cut(field, offset, 1)
  if text.is_empty() || text == " " {
    return None
  }
  let value = integer(text)
  if value < 0 || value > maximum {
    raise Invalid("invalid observation indicator")
  }
  Some(value)
}

///|
/// Read a physical, uncorrected observation value and retain its two indicators.
pub fn parse_observation(field : String) -> Observation raise RinexError {
  if field.length() > 16 {
    raise Invalid("observation field exceeds sixteen columns")
  }
  let raw = padded(field, 16)
  let number = cut(raw, 0, 14).trim().to_owned()
  {
    value: if number.is_empty() {
      None
    } else {
      Some(decimal(number))
    },
    lli: indicator(raw, 14, 7),
    ssi: indicator(raw, 15, 9),
    raw,
  }
}

///|
pub fn Observation::spelling(self : Observation) -> String {
  self.raw
}

///|
fn satellite_id(line : String) -> String raise RinexError {
  let system = cut(line, 0, 1)
  let number = integer(cut(line, 1, 2))
  if !valid_system(system) || number < 1 || number > 99 {
    raise Invalid("invalid satellite identifier")
  }
  system + (if number < 10 { "0" } else { "" }) + number.to_string()
}
