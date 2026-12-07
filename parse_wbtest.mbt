///|
fn small_file() -> String {
  [
    header_line(
      "     3.04           OBSERVATION DATA    M", "RINEX VERSION / TYPE",
    ),
    header_line("G    2 C1C L1C", "SYS / # / OBS TYPES"),
    header_line("source metadata retained", "UNFAMILIAR LABEL"),
    header_line("", "END OF HEADER"),
    "> 2020 01 02 03 04 05.1234567  0  1      -0.123456789012",
    "G01" + padded("      1234.50017", 16) + spaces(16),
    "> 2020 01 02 03 04 06.0000000  4  1",
    header_line("new antenna note", "COMMENT"),
    "> 2020 01 02 03 04 07.0000000  6  1",
    "G01" + padded("             1", 16) + spaces(16),
  ].join("\n") +
  "\n"
}

///|
test "preserve unknown metadata, clock and event record round trip" {
  let document = parse(small_file())
  assert_eq(document.version, "3.04")
  assert_eq(document.epochs.length(), 3)
  assert_eq(document.epochs[0].clock_offset, Some(-0.123456789012))
  assert_eq(document.epochs[0].satellites[0].observations[1].value, None)
  let written = parse(document.write())
  assert_eq(written.header, document.header)
  assert_eq(written.epochs[1].records, document.epochs[1].records)
  assert_eq(written.epochs[2].flag, 6)
  assert_eq(written.epochs[0].time.unwrap().second_ticks, 51234567)
}
