extends GutTest


func test_focus_centres_the_cluster() -> void:
	var scroll := MapFocus.scroll_y([1000.0, 1200.0], 400.0, 2000.0)
	assert_eq(scroll, 900)


func test_focus_clamps_to_the_sheet() -> void:
	assert_eq(MapFocus.scroll_y([20.0], 400.0, 2000.0), 0)
	assert_eq(MapFocus.scroll_y([1900.0], 400.0, 2000.0), 1600)


func test_a_later_row_sits_higher_than_the_start() -> void:
	var start := MapFocus.scroll_y([1600.0], 600.0, 1800.0)
	var later := MapFocus.scroll_y([700.0, 812.0], 600.0, 1800.0)
	assert_gt(start, later)
	assert_gt(later, 0)
