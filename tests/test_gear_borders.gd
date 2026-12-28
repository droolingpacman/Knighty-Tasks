extends TestCase
## The drawn borders of gear (UITheme.gear_border): one for each grade and star.


func test_every_rank_has_a_border_of_its_own() -> void:
	var sheet := (load("res://assets/sprites/ui/gear_borders.png") as Texture2D).get_image()
	var seen := {}
	for rank in Balance.RANKS:
		var region := UITheme.gear_border(rank).region_rect
		assert_true(Rect2(Vector2.ZERO, sheet.get_size()).encloses(region), "rank %d is on the sheet" % rank)
		var img := sheet.get_region(Rect2i(region))
		assert_true(not img.is_invisible(), "rank %d is drawn" % rank)
		seen[img.get_data().hex_encode()] = true
	assert_eq(seen.size(), Balance.RANKS, "no two are the same")


func test_a_border_is_drawn_at_whole_pixels() -> void:
	for px in [2, 3, 4]:
		var sb := UITheme.gear_border(0, px)
		var drawn: Vector2 = UITheme.GEAR_TILE * px + Vector2.ONE * 2.0 * sb.expand_margin_left
		assert_eq(drawn, UITheme.GEAR_BORDER_SIZE * px, "at %d" % px)


func test_an_item_not_found_yet_is_dim() -> void:
	var state := PlayerState.new()
	state.items = {GearDB.item_id("weapon", 5): {"level": 0, "count": 0}}
	var cell := ItemCell.new()
	cell.show_item(state, "weapon", 5)
	assert_eq(cell.frame_art, UITheme.gear_border(5))
	cell.show_item(state, "weapon", 6)
	assert_eq(cell.frame_art, UITheme.gear_border(6, UITheme.PX, true))
	cell.free()
