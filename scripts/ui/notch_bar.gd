class_name NotchBar
extends Control
## A row of notches that fill up one after another: a drill's way to its next milestone, a Technique's to its highest level.

const HEIGHT := 14.0
const GAP := 4.0
const EMPTY := Color("272b33")

var count := 10
var color := UITheme.CYAN
var filled := 0.0: ## In notches: 2.5 fills two and half of the third.
	set(value):
		filled = value
		queue_redraw()


func _init(notches := 10, tint := UITheme.CYAN) -> void:
	count = notches
	color = tint
	custom_minimum_size = Vector2(0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := (size.x - GAP * (count - 1)) / count
	for i in count:
		var from := roundf(i * (w + GAP))
		var notch := Rect2(from, 0, roundf(i * (w + GAP) + w) - from, HEIGHT)
		draw_rect(notch, UITheme.INK)
		notch = notch.grow(-2)
		draw_rect(notch, EMPTY)
		notch.size.x = roundf(notch.size.x * clampf(filled - i, 0.0, 1.0))
		if notch.size.x > 0.0:
			draw_rect(notch, color.darkened(0.15))
			notch.size.y = 3 # a lit top edge
			draw_rect(notch, color.lightened(0.25))
