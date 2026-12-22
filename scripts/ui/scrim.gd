class_name Scrim
extends RefCounted
## The dimmed backdrop behind a pop-up. It lives in the viewport the pop-up opened from, so a
## pop-up over another dims that one too, and it keeps taps from reaching what's underneath.

const COLOR := Color(0, 0, 0, 0.55)
const LAYER := 100 ## Above the game, below pop-ups (subwindows draw on top).

var rect: ColorRect ## Null until the pop-up first shows.
var _layer: CanvasLayer


## Gives `d` a backdrop that shows and hides with it. tap_closes: a tap outside the pop-up hides
## it (the pop-up must not be exclusive, or those taps never arrive).
static func attach(d: Window, tap_closes := false) -> Scrim:
	var s := Scrim.new()
	# Lambdas, not method callables: they keep `s` alive as long as the dialog.
	d.visibility_changed.connect(func():
		if d.visible:
			s._show(d, tap_closes)
		elif s.rect != null:
			s.rect.visible = false)
	d.tree_exiting.connect(func():
		if s._layer != null:
			s._layer.queue_free()
			s._layer = null
			s.rect = null)
	return s


func _show(d: Window, tap_closes: bool) -> void:
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = LAYER
		rect = ColorRect.new()
		rect.color = COLOR
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_STOP
		if tap_closes:
			rect.gui_input.connect(func(event: InputEvent):
				if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
					rect.accept_event()
					d.hide())
		_layer.add_child(rect)
		d.get_parent().get_viewport().add_child(_layer)
	rect.visible = true
