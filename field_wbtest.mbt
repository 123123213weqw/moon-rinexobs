///|
test "blank measurement retains independent indicators and D exponent" {
  let a = parse_observation("              17")
  assert_eq(a.value, None)
  assert_eq(a.lli, Some(1))
  assert_eq(a.ssi, Some(7))
  assert_eq(a.spelling(), "              17")
  let b = parse_observation("  1.234567D+03 9")
  assert_eq(b.value, Some(1234.567))
  assert_eq(b.ssi, Some(9))
  assert_eq(satellite_id("G 7"), "G07")
}
