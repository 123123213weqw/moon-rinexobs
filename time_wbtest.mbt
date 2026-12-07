///|
test "exact fractional calendar comparison retains 100 ns" {
  let a = parse_time("2020 02 29 23 59 59.9999998")
  let b = parse_time("2020 02 29 23 59 59.9999999")
  assert_eq(a.compare(b), -1)
  assert_eq(b.second_ticks, 599999999)
  assert_eq(parse_time("2020 02 29 23 59 60.0000000").second_ticks, 600000000)
}

///|
test "reject invalid date and precision" {
  try {
    ignore(parse_time("2019 02 29 00 00 00.0"))
    fail("bad date accepted")
  } catch {
    Invalid(_) => ()
    error => raise error
  }
  try {
    ignore(parse_time("2020 01 01 00 00 00.00000001"))
    fail("inexact epoch accepted")
  } catch {
    Invalid(_) => ()
    error => raise error
  }
}
