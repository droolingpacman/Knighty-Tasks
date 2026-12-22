class_name FavorsDialog
extends AcceptDialog
## Vesper's Favors, opened from her lantern over the battle (FavorButton): what she says about the current one
## (where to go, or that it's done), the favor itself on a parchment note with its progress and pay, and
## Claim once it's done. It stays open after a claim only while the next one can be claimed too.

const WIDTH := 620.0
const PAPER := Color("cdb88d")
const PAPER_READY := Color("ecd592")
const PAPER_EDGE := Color("7d6338")
const INK := Color("2a1e12")
const INK_DIM := Color("4e3b22")

var speech: Label
var _note: PanelContainer
var _goal: Label
var _count: Label
var _bar: ProgressBar
var _stars: Label
var _scrolls: Label
var _place: Label
var _claim: Button


static func open(parent: Node) -> FavorsDialog:
	var d := FavorsDialog.new()
	parent.add_child(d)
	d.popup_centered()
	return d


func _init() -> void:
	ok_button_text = "Close"
	# Not exclusive, so a tap outside reaches the backdrop and closes it.
	exclusive = false
	transient = true
	var box := UITheme.frame_dialog(self)
	Scrim.attach(self, true)
	box.custom_minimum_size.x = WIDTH
	box.add_child(UITheme.title_band("Vesper's Favors"))

	var talk := HBoxContainer.new()
	talk.add_theme_constant_override("separation", 16)
	box.add_child(talk)
	talk.add_child(VesperSays.face(2))
	speech = UITheme.label("", 24)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.custom_minimum_size.x = WIDTH - VesperSays.FACE.size.x * 2 - 16.0 # or it's first measured 1 px wide, and tall
	speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	talk.add_child(speech)

	_note = PanelContainer.new()
	box.add_child(_note)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 10)
	_note.add_child(lines)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	lines.add_child(top)
	_goal = UITheme.label("", 26, INK)
	_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal.custom_minimum_size.x = 440.0
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(_goal)
	_count = UITheme.label("", 24, INK_DIM)
	top.add_child(_count)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 16)
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.add_theme_stylebox_override("fill", UITheme.bar_fill(UITheme.GOLD))
	lines.add_child(_bar)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	lines.add_child(foot)
	_stars = _pay(foot, "stars")
	_scrolls = _pay(foot, "scrolls")
	_place = UITheme.label("", 22, INK_DIM)
	_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_child(_place)

	_claim = UITheme.accent(UITheme.button("Claim", 26))
	_claim.custom_minimum_size = Vector2(240, 68)
	_claim.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_claim.pressed.connect(_on_claim)
	box.add_child(_claim)
	visibility_changed.connect(func():
		if not visible:
			queue_free())


func _ready() -> void:
	Game.changed.connect(refresh)
	refresh()


## A reward's icon and amount.
func _pay(parent: Control, currency: String) -> Label:
	var icon := TextureRect.new()
	icon.texture = CurrencyChip.icon_of(currency)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(32, 32)
	parent.add_child(icon)
	var l := UITheme.label("", 24, INK)
	l.custom_minimum_size.x = 28
	parent.add_child(l)
	return l


func refresh() -> void:
	var s := Game.state
	var step := VesperFavors.current(s)
	if step.is_empty():
		return
	var done := VesperFavors.is_done(step, s, Game.journal)
	speech.text = VesperFavors.THANKS if done \
		else VesperFavors.HINTS[VesperFavors.way(step, s, Game.journal, DayKey.today())["hint"]]
	_goal.text = VesperFavors.text(step)
	_count.text = "Done" if done else "%d/%d" % [VesperFavors.progress(step, s, Game.journal), step[2]]
	_bar.value = float(VesperFavors.progress(step, s, Game.journal)) / float(step[2])
	_stars.text = str(step[3])
	_scrolls.text = str(step[4])
	_place.text = "Favor %d of %d" % [s.errand + 1, VesperFavors.count()]
	_note.add_theme_stylebox_override("panel", UITheme.box(PAPER_READY if done else PAPER,
		UITheme.GOLD if done else PAPER_EDGE, 2, 6, 18))
	_claim.visible = done
	reset_size()


func _on_claim() -> void:
	Game.claim_favor()
	if not VesperFavors.can_claim(Game.state, Game.journal):
		hide()
