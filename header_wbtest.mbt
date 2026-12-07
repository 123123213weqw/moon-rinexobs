///|
test "constellation observation schemas retain continuation ordering" {
  let first = header_line(
    "G   15 C1C L1C D1C S1C C2W L2W D2W S2W C5Q L5Q D5Q S5Q C1W", "SYS / # / OBS TYPES",
  )
  let second = header_line("       L1W S1W", "SYS / # / OBS TYPES")
  let schema = schemas_from([first, second], Map([]))
  assert_eq(schema["G"].length(), 15)
  assert_eq(schema["G"][14], "S1W")
}
