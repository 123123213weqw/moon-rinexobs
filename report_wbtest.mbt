///|
test "availability counts missing fields, not absent satellites" {
  let document = parse(small_file())
  let rows = document.availability()
  assert_eq(rows.length(), 2)
  assert_eq(rows[0].opportunities, 1)
  assert_eq(rows[0].present, 1)
  assert_eq(rows[1].missing, 1)
  assert_eq(rows[1].loss_of_lock, 0)
  assert_true(
    document.report_json().stringify().contains("cycle_slip_satellites"),
  )
}
