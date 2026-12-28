class_name ReflowGrid
extends GridContainer
## A grid that picks its column count from the width it's given: as many columns of
## at least `cell_width` as fit, up to `max_columns`. On a phone a list stays one column;
## on a wide screen (a foldable opened, ScreenFit) it splits into two or more. The width
## read is the parent's, so it also works inside a CenterContainer, which only gives
## the grid its minimum size. Children that should share a column's width need
## SIZE_EXPAND_FILL.

signal columns_changed(columns: int)

var cell_width := 600.0 ## 0: the first child's minimum width.
var max_columns := 0 ## 0: no limit.
var all_or_one := false ## `max_columns` or a single one, for groups that show one at a time until all fit.


func _init(cell := 600.0, most := 0) -> void:
	cell_width = cell
	max_columns = most
	columns = 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PARENTED:
		var p := get_parent() as Control
		if p and not p.resized.is_connected(_reflow):
			p.resized.connect(_reflow)
	elif what == NOTIFICATION_RESIZED or what == NOTIFICATION_READY:
		_reflow()


## How many columns fit in `width` with cells of `cell` and `gap` between them.
static func columns_for(width: float, cell: float, gap: float, most := 0) -> int:
	var n := maxi(1, floori((width + gap) / (cell + gap)))
	return mini(n, most) if most > 0 else n


func _reflow() -> void:
	var p := get_parent() as Control
	var width := p.size.x if p else size.x
	if width <= 0.0:
		return
	var cell := cell_width
	if cell <= 0.0:
		if get_child_count() == 0:
			return
		cell = (get_child(0) as Control).get_combined_minimum_size().x
	var n := columns_for(width, cell, float(get_theme_constant("h_separation")), max_columns)
	if all_or_one and n < max_columns:
		n = 1
	if n != columns:
		columns = n
		columns_changed.emit(n)
