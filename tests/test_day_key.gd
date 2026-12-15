extends TestCase


func test_shift_forward_across_year_end() -> void:
	assert_eq(DayKey.shift("2026-12-31", 1), "2027-01-01")


func test_shift_backward_across_month() -> void:
	assert_eq(DayKey.shift("2026-03-01", -1), "2026-02-28")


func test_shift_handles_leap_year() -> void:
	assert_eq(DayKey.shift("2028-02-28", 1), "2028-02-29")


func test_weekday() -> void:
	assert_eq(DayKey.weekday("2026-12-15"), 2, "(Tuesday)")
	assert_eq(DayKey.weekday("2026-12-20"), 0, "(Sunday)")


func test_is_valid() -> void:
	assert_true(DayKey.is_valid("2026-12-15"))
	assert_false(DayKey.is_valid("2026-02-31"))
	assert_false(DayKey.is_valid("12/15/2026"))
	assert_false(DayKey.is_valid(""))


func test_today_is_valid() -> void:
	assert_true(DayKey.is_valid(DayKey.today()))
