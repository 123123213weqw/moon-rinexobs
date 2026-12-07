///|
fn label(line : String) -> String {
  cut(line, 60, 20).trim().to_owned()
}

///|
fn valid_system(system : String) -> Bool {
  ["G", "R", "E", "J", "C", "I", "S"].contains(system)
}

///|
fn valid_code(code : String) -> Bool {
  code.length() == 3 &&
  "CLDS".contains(cut(code, 0, 1)) &&
  code[1] >= '1' &&
  code[1] <= '9' &&
  code[2] >= 'A' &&
  code[2] <= 'Z'
}

///|
/// Register a complete group of SYS / # / OBS TYPES, including continuations.
fn schemas_from(
  lines : Array[String],
  previous : Map[String, Array[String]],
) -> Map[String, Array[String]] raise RinexError {
  let result = previous.copy()
  let seen : Map[String, Bool] = Map([])
  let mut position = 0
  while position < lines.length() {
    let line = lines[position]
    position += 1
    if label(line) != "SYS / # / OBS TYPES" {
      continue
    }
    let system = cut(line, 0, 1)
    if !valid_system(system) || seen.contains(system) {
      raise Invalid("invalid or repeated observation system")
    }
    seen[system] = true
    let count = integer(cut(line, 3, 3))
    if count < 1 || count > 256 {
      raise Invalid("observation schema limit")
    }
    let codes : Array[String] = []
    let mut current = line
    while codes.length() < count {
      for index in 0..<13 {
        if codes.length() == count {
          break
        }
        let code = cut(current, 7 + index * 4, 3).trim().to_owned()
        if !valid_code(code) || codes.contains(code) {
          raise Invalid("invalid or repeated observation code")
        }
        codes.push(code)
      }
      if codes.length() < count {
        if position == lines.length() {
          raise Invalid("missing schema continuation")
        }
        current = lines[position]
        position += 1
        if label(current) != "SYS / # / OBS TYPES" ||
          !cut(current, 0, 7).trim().is_empty() {
          raise Invalid("invalid schema continuation")
        }
      }
    }
    result[system] = codes
  }
  result
}

///|
fn header_line(body : String, tag : String) -> String {
  padded(body, 60) + tag
}
