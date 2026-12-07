///|
test "selection repairs schema and counts and retains event context" {
  let original = parse(small_file())
  let selected = original.select(
    codes=["L1C"],
    end=parse_time("2020 01 02 03 04 06"),
  )
  assert_eq(selected.epochs.length(), 2)
  assert_eq(selected.epochs[0].satellites[0].codes, ["L1C"])
  assert_eq(selected.epochs[0].satellites[0].observations[0].value, None)
  assert_eq(selected.epochs[1].flag, 4)
  assert_eq(parse(selected.write()).schemas["G"], ["L1C"])
}
