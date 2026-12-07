///|
extern "js" fn load(path : String) -> FixedArray[String] =
  #| path => {
  #|   try {
  #|     const fs = process.getBuiltinModule("fs");
  #|     if (!fs.statSync(path).isFile() || fs.statSync(path).size > 32000000) return ["", "input exceeds limit"];
  #|     return [new TextDecoder("ascii", {fatal: true}).decode(fs.readFileSync(path)), ""];
  #|   } catch (error) { return ["", String(error.code || error.message)]; }
  #| }

///|
extern "js" fn resolve(document : String, file : String) -> String =
  #| (document, file) => {
  #|   const path = process.getBuiltinModule("path");
  #|   return path.resolve(path.dirname(document), file);
  #| }

///|
extern "js" fn save(path : String, content : String) -> Bool =
  #| (path, content) => {
  #|   const fs = process.getBuiltinModule("fs");
  #|   const file = path + "." + process.getBuiltinModule("crypto").randomUUID() + ".tmp";
  #|   try {
  #|     fs.writeFileSync(file, content, {flag: "wx"});
  #|     fs.linkSync(file, path);
  #|     return true;
  #|   } catch { return false; }
  #|   finally { try { fs.unlinkSync(file); } catch {} }
  #| }

///|
extern "js" fn exit_error(message : String) -> Unit =
  #| message => { console.error(message); process.exitCode = 1; }

///|
fn read(path : String) -> String raise @rinex.RinexError {
  let input = load(path)
  if input[1] != "" {
    raise @rinex.Invalid("cannot read input: " + input[1])
  }
  input[0]
}

///|
fn required(
  fields : Map[String, Json],
  name : String,
) -> String raise @rinex.RinexError {
  guard fields.get(name) is Some(String(text)) else {
    raise @rinex.Invalid("expected string field " + name)
  }
  text
}

///|
fn optional_time(
  fields : Map[String, Json],
  name : String,
) -> @rinex.EpochTime? raise @rinex.RinexError {
  match fields.get(name) {
    None | Some(Null) => None
    Some(String(text)) => Some(@rinex.parse_time(text))
    _ => raise @rinex.Invalid("invalid time selection " + name)
  }
}

///|
fn strings(
  fields : Map[String, Json],
  name : String,
) -> Array[String] raise @rinex.RinexError {
  match fields.get(name) {
    None => []
    Some(Array(values)) =>
      values.map(value => {
        guard value is String(text) else {
          raise @rinex.Invalid("expected string array")
        }
        text
      })
    _ => raise @rinex.Invalid("expected string array " + name)
  }
}

///|
fn main {
  let args = @env.args()
  let usage = "Usage: audit INPUT.obs | data INPUT.obs | select REQUEST.json"
  try {
    if args.length() != 4 {
      raise @rinex.Invalid(usage)
    }
    let document = args[3]
    if args[2] == "audit" || args[2] == "data" {
      let observations = @rinex.parse(read(document))
      println(
        (if args[2] == "data" {
          observations.data_json()
        } else {
          observations.report_json()
        }).stringify(),
      )
    } else if args[2] == "select" {
      guard @json.parse(read(document)) is Object(fields) else {
        raise @rinex.Invalid("selection request must be an object")
      }
      for key, _ in fields {
        if !["input", "output", "start", "end", "systems", "codes"].contains(
            key,
          ) {
          raise @rinex.Invalid("unknown request field " + key)
        }
      }
      let observations = @rinex.parse(
        read(resolve(document, required(fields, "input"))),
      )
      let selected = observations.select(
        start?=optional_time(fields, "start"),
        end?=optional_time(fields, "end"),
        systems=strings(fields, "systems"),
        codes=strings(fields, "codes"),
      )
      let output = selected.write()
      if !save(resolve(document, required(fields, "output")), output) {
        raise @rinex.Invalid(
          "cannot create output, existing files are protected",
        )
      }
      println(selected.report_json().stringify())
    } else {
      raise @rinex.Invalid(usage)
    }
  } catch {
    error => {
      let message = match error {
        @rinex.Invalid(message) => message
        _ => error.to_string()
      }
      exit_error(Json::object({ "error": Json(message) }).stringify())
    }
  }
}
