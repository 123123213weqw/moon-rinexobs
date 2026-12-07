///|
test "header events change the subsequent constellation schema" {
  let raw = [
      header_line(
        "     3.04           OBSERVATION DATA    M", "RINEX VERSION / TYPE",
      ),
      header_line("E    1 C1C", "SYS / # / OBS TYPES"),
      header_line("", "END OF HEADER"),
      "> 2020 01 02 03 04 05.0000000  1  1",
      "E11" + padded("        10.000", 16),
      ">" + spaces(30) + "4  1",
      header_line("E    2 C1C L1C", "SYS / # / OBS TYPES"),
      "> 2020 01 02 03 04 06.0000000  0  1",
      "E11" + padded("        12.000", 16) + "        15.00037",
    ].join("\n") +
    "\n"
  let document = parse(raw)
  assert_true(document.epochs[1].time is None)
  assert_eq(document.epochs[2].satellites[0].codes, ["C1C", "L1C"])
  let rows = document.availability()
  assert_eq(rows[1].opportunities, 1)
  assert_eq(rows[1].loss_of_lock, 1)
  assert_eq(rows[1].half_cycle, 1)
  let reimported = parse(document.select(codes=["C1C"]).write())
  assert_eq(reimported.epochs[2].satellites[0].codes, ["C1C"])
}

///|
test "reject truncated epochs, invalid indicators and duplicate satellites" {
  for
    raw in [
      small_file().replace(old="  0  1", new="  0  2"),
      small_file().replace(old="1234.50017", new="1234.50097"),
      small_file().replace(old="G01", new="X01"),
      small_file().replace(old="     3.04", new="     3.05"),
    ] {
    try {
      ignore(parse(raw))
      fail("invalid observation accepted")
    } catch {
      Invalid(_) => ()
      error => raise error
    }
  }
}
