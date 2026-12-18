class_name TouchScroll
## Makes every scrolling list drag with a finger from anywhere on it.
##
## A ScrollContainer only sees a touch if no control under the finger stops it,
## and buttons, panels and tiles stop touches by default, so lists only scrolled
## from the gaps between them. Here every control inside a ScrollContainer passes
## touches on instead (it still gets them first). Once the finger moves past the
## dead zone the list scrolls and tells the buttons under it to drop the press,
## so a drag never taps anything.
##
## Left alone: sliders, text boxes and other value controls (a drag there
## should change them), and anything inside a button (a small button inside a
## tappable row stops touches so the row doesn't fire too).

const DEADZONE := 18 ## Pixels a finger may wobble on a tap before it counts as a scroll.


## Watches the tree so lists built later (pages, dialogs, rows) are covered too.
static func install(tree: SceneTree) -> void:
	if not tree.node_added.is_connected(_on_node_added): # the main scene can be reloaded (reset cheat)
		tree.node_added.connect(_on_node_added)
	for scroll in tree.root.find_children("*", "ScrollContainer", true, false):
		prepare(scroll)


## Sets up one scroll container and everything in it.
static func prepare(scroll: ScrollContainer) -> void:
	scroll.scroll_deadzone = DEADZONE
	for c in scroll.find_children("*", "Control", true, false):
		_pass_touches(c)


static func _on_node_added(node: Node) -> void:
	if node is Control:
		# Deferred: the code building a control often sets its filter after adding it.
		_check.call_deferred(node)


static func _check(node) -> void: # Untyped: the node may be freed by now.
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	if node is ScrollContainer:
		prepare(node)
	else:
		_pass_touches(node)


## Lets a control pass touches on to the list it sits in, if it's in one.
static func _pass_touches(c: Control) -> void:
	if c.mouse_filter != Control.MOUSE_FILTER_STOP or (c is Range and not c is ProgressBar) \
			or c is LineEdit or c is TextEdit:
		return
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		if p is BaseButton or p is Window:
			return
		p = p.get_parent()
