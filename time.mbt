///|
fn words(text : String) -> Array[String] {
  text
  .split(" ")
  .filter(fn(part) { !part.is_empty() })
  .map(fn(part) { part.to_owned() })
  .collect()
}

///|
/// Parse calendar fields without a floating-point timestamp conversion.
pub fn parse_time(text : String) -> EpochTime raise RinexError {
  let fields = words(text)
  if fields.length() != 6 {
    raise Invalid("epoch needs six calendar fields")
  }
  let year = integer(fields[0])
  let month = integer(fields[1])
  let day = integer(fields[2])
  let hour = integer(fields[3])
  let minute = integer(fields[4])
  let second = fields[5]
  let decimal_parts : Array[String] = second
    .split(".")
    .map(fn(p) { p.to_owned() })
    .collect()
  if decimal_parts.length() > 2 || decimal_parts.is_empty() {
    raise Invalid("invalid epoch second")
  }
  let whole = integer(decimal_parts[0])
  let fraction = if decimal_parts.length() == 2 { decimal_parts[1] } else { "" }
  if fraction.length() > 7 ||
    !fraction.iter().all(fn(c) { c >= '0' && c <= '9' }) {
    raise Invalid("epoch precision exceeds seven decimal places")
  }
  let ticks = if fraction.is_empty() {
    0
  } else {
    integer(fraction + "0000000"[0:7 - fraction.length()].to_owned())
  }
  if year < 1 ||
    year > 9999 ||
    month < 1 ||
    month > 12 ||
    hour < 0 ||
    hour > 23 ||
    minute < 0 ||
    minute > 59 ||
    whole < 0 ||
    whole > 60 {
    raise Invalid("invalid calendar epoch")
  }
  let leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
  let days = match month {
    2 => if leap { 29 } else { 28 }
    4 | 6 | 9 | 11 => 30
    _ => 31
  }
  if day < 1 || day > days {
    raise Invalid("invalid calendar day")
  }
  {
    year,
    month,
    day,
    hour,
    minute,
    second_ticks: whole * 10000000 + ticks,
    text,
  }
}

///|
/// Compare epochs within the file's unchanged time system.
pub fn EpochTime::compare(self : EpochTime, other : EpochTime) -> Int32 {
  for
    pair in [
      (self.year, other.year),
      (self.month, other.month),
      (self.day, other.day),
      (self.hour, other.hour),
      (self.minute, other.minute),
      (self.second_ticks, other.second_ticks),
    ] {
    if pair.0 < pair.1 {
      return -1
    }
    if pair.0 > pair.1 {
      return 1
    }
  }
  0
}

///|
pub fn EpochTime::spelling(self : EpochTime) -> String {
  self.text
}
