class_name TechniquesPanel
extends VBoxContainer
## Skills › Techniques: the passive tree bought with Scrolls. Four rows of
## three; each row opens with a promotion and points spent in rows above.

var _summary: Label
var _row_headers: Array[Label] = []
var _cards := {} ## id -> {"panel", "title", "level", "detail", "buy"}


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	_summary = UITheme.label("", 20, UITheme.DIM)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.add_child(_summary)
	top.add_child(CurrencyChip.new("scrolls", 26))
	add_child(top)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	for row in Techniques.ROWS.size():
		var header := UITheme.label("", 19, UITheme.CYAN)
		list.add_child(header)
		_row_headers.append(header)
		var cards := HBoxContainer.new()
		cards.add_theme_constant_override("separation", 12)
		list.add_child(cards)
		for id in Techniques.ids_in_row(row):
			cards.add_child(_card(id))

	Game.changed.connect(refresh)
	refresh()


func _card(id: String) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var title := UITheme.label(Techniques.LIST[id][0], 19)
	title.clip_text = true
	box.add_child(title)
	var level := UITheme.label("", 22, UITheme.CYAN.darkened(0.15))
	box.add_child(level)
	var detail := UITheme.label("", 16, UITheme.DIM)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(0, 44)
	box.add_child(detail)
	var buy := UITheme.button("", 20)
	buy.custom_minimum_size = Vector2(0, 64)
	buy.icon = load("res://assets/sprites/icons/scroll.png")
	buy.add_theme_constant_override("icon_max_width", 28)
	UITheme.hold_repeat(buy, _buy.bind(id))
	box.add_child(buy)
	_cards[id] = {"panel": panel, "title": title, "level": level, "detail": detail, "buy": buy}
	return panel


## The first Technique that can be bought, else the first of all, for Vesper's guide.
func guide_target(_what: String) -> Control:
	for id in _cards:
		if Techniques.can_buy(Game.state, id):
			return _cards[id]["buy"]
	return _cards.values()[0]["buy"]


func _buy(id: String) -> void:
	if Techniques.buy(Game.state, id):
		Sound.play("upgrade")
		Game.stats_changed()


func refresh() -> void:
	if _summary == null:
		return
	var s := Game.state
	var spent := 0
	for id in s.techniques:
		spent += s.techniques[id]
	_summary.text = "%d points spent. Techniques are permanent and paid with Scrolls." % spent
	for row in Techniques.ROWS.size():
		var need_rank: int = Techniques.ROWS[row][0]
		var need_pts: int = Techniques.ROWS[row][1]
		var open := Techniques.row_open(s, row)
		var text := "Row %d" % (row + 1)
		if open:
			text += " · open"
		else:
			var reasons := []
			if s.rank < need_rank:
				reasons.append("promote to %s" % Promotion.name_of(need_rank))
			var have := Techniques.points_before_row(s, row)
			if have < need_pts:
				reasons.append("%d/%d points in rows above" % [have, need_pts])
			text += " · 🔒 " + ", ".join(reasons)
		_row_headers[row].text = text
		_row_headers[row].add_theme_color_override("font_color", UITheme.CYAN if open else UITheme.DIM)
		for id in Techniques.ids_in_row(row):
			var c: Dictionary = _cards[id]
			var lvl := Techniques.level(s, id)
			var max_lvl: int = Techniques.LIST[id][4]
			c["panel"].add_theme_stylebox_override("panel", 
				UITheme.row(10, Color.WHITE, 0.05 if open else 0.02))
			c["level"].text = "Lv %d/%d" % [lvl, max_lvl]
			c["title"].add_theme_color_override("font_color", UITheme.TEXT if open else UITheme.DIM)
			c["detail"].text = Techniques.effect_text(id, maxi(lvl, 1)) + ("" if lvl > 0 else " at Lv 1")
			var b: Button = c["buy"]
			if Techniques.is_maxed(s, id):
				b.text = "MAX"
				b.icon = null
				b.disabled = true
			else:
				b.text = "%d" % Techniques.cost(s, id)
				b.disabled = not Techniques.can_buy(s, id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		refresh()
