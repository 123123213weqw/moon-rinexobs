///|
pub(all) suberror RinexError {
  Invalid(String)
}

///|
/// Calendar fields retain 100-nanosecond precision and the source time system.
pub struct EpochTime {
  year : Int32
  month : Int32
  day : Int32
  hour : Int32
  minute : Int32
  second_ticks : Int32
  priv text : String
}

///|
/// A field retains the exact source spelling, including blanks and indicators.
pub struct Observation {
  value : Double?
  lli : Int32?
  ssi : Int32?
  priv raw : String
}

///|
pub struct Satellite {
  id : String
  codes : Array[String]
  observations : Array[Observation]
}

///|
/// Flags 2–5 contain special records. Flag 6 contains cycle-slip records.
pub struct Epoch {
  time : EpochTime?
  flag : Int32
  clock_offset : Double?
  satellites : Array[Satellite]
  records : Array[String]
  priv line : String
}

///|
pub struct ObservationFile {
  version : String
  header : Array[String]
  schemas : Map[String, Array[String]]
  epochs : Array[Epoch]
}

///|
fn cut(line : String, start : Int32, count : Int32) -> String {
  if start >= line.length() {
    ""
  } else {
    let end = @cmp.minimum(start + count, line.length())
    line[start:end].to_owned()
  }
}

///|
fn spaces(count : Int32) -> String {
  let result = StringBuilder()
  for _ in 0..<count {
    result.write_string(" ")
  }
  result.to_string()
}

///|
fn padded(line : String, width : Int32) -> String {
  line + spaces(@cmp.maximum(0, width - line.length()))
}

///|
fn integer(text : String) -> Int32 raise RinexError {
  @string.parse_int(text.trim()) catch {
    _ => raise Invalid("invalid integer " + text)
  }
}

///|
fn decimal(text : String) -> Double raise RinexError {
  let text = text.replace(old="D", new="E").replace(old="d", new="e")
  let number = @string.parse_double(text.trim()) catch {
    _ => raise Invalid("invalid numeric field " + text)
  }
  if number != number || number - number != 0.0 {
    raise Invalid("non-finite numeric field")
  }
  number
}
