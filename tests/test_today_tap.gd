extends TestCase
## What a tap on a Today row or its check box does to a task.


func test_row_tap_checks_an_undone_task() -> void:
	assert_true(TodayPanel.tap_result(false, false))


func test_row_tap_leaves_a_done_task_checked() -> void:
	assert_true(TodayPanel.tap_result(true, false))


func test_box_tap_unchecks_a_done_task() -> void:
	assert_false(TodayPanel.tap_result(true, true))


func test_box_tap_checks_an_undone_task() -> void:
	assert_true(TodayPanel.tap_result(false, true))
