class_name DayKey
extends RefCounted
## Helpers for "day keys": dates stored as "YYYY-MM-DD" strings.
## The task log is organized by day key, so these get used everywhere.

## Today's date in the phone's local time zone, e.g. "2026-12-15".
static func today() -> String:
	return Time.get_date_string_from_system()


## Minutes since midnight on the phone's clock, 0 to 1439.
static func minute_now() -> int:
	var t := Time.get_time_dict_from_system()
	return t["hour"] * 60 + t["minute"]


## Returns the day key `days` days after `key` (negative goes back in time).
static func shift(key: String, days: int) -> String:
	# Noon avoids any daylight-saving edge cases when adding whole days.
	var unix := Time.get_unix_time_from_datetime_string(key + "T12:00:00")
	return Time.get_date_string_from_unix_time(int(unix) + days * 86400)


## Day of week for `key`: 0 = Sunday, 1 = Monday ... 6 = Saturday.
static func weekday(key: String) -> int:
	var unix := Time.get_unix_time_from_datetime_string(key + "T12:00:00")
	return Time.get_datetime_dict_from_unix_time(int(unix))["weekday"]


## True if `key` looks like a valid "YYYY-MM-DD" date.
static func is_valid(key: String) -> bool:
	var regex := RegEx.create_from_string("^\\d{4}-\\d{2}-\\d{2}$")
	if regex.search(key) == null:
		return false
	var year := key.substr(0, 4).to_int()
	var month := key.substr(5, 2).to_int()
	var day := key.substr(8, 2).to_int()
	return month >= 1 and month <= 12 and day >= 1 and day <= days_in_month(year, month)


static func days_in_month(year: int, month: int) -> int:
	if month == 2:
		var leap := (year % 4 == 0 and year % 100 != 0) or year % 400 == 0
		return 29 if leap else 28
	return 30 if month in [4, 6, 9, 11] else 31
