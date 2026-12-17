class_name ItemCell
extends CollectionTile
## A gear tile: the item in its grade's frame with its stars, "+N" enhance level
## and awakenings in the corner, an "E" badge when equipped, and its copies as a
## bar under the frame (full means it can merge). Locked items are dark silhouettes;
## the next one to unlock gets a gold frame. A red dot marks a tile that can merge
## or beats the item equipped in its slot.

const SIZE := Vector2(148, 140)
const ICON := 128 ## The 32 px icons at 4x; most leave a margin, so badge and stars stay clear.

var slot := ""
var rank := 0


func _init() -> void:
	super(SIZE)
	icon_rect.size = Vector2(ICON, ICON)
	icon_rect.position = Vector2((SIZE.x - ICON) / 2, 2)


func show_item(state: PlayerState, item_slot: String, item_rank: int, next := false) -> void:
	slot = item_slot
	rank = item_rank
	var it = state.items.get(GearDB.item_id(slot, rank))
	var c := GearDB.grade_color(rank)
	icon_rect.texture = load("res://assets/sprites/icons/gear/%s_%d.png" % [slot, Balance.grade_of(rank)])
	bottom.text = GearDB.stars(rank)
	if it == null:
		icon_rect.modulate = Color(0, 0, 0, 0.75)
		bottom.modulate.a = 0.4
		corner.text = ""
		badge.text = ""
		dot.visible = false
		set_bar(-1.0)
		if next:
			set_frame(Color("1c1708"), UITheme.GOLD, 3)
		else:
			set_frame(Color("101216"), c.darkened(0.6), 2)
		return
	icon_rect.modulate = Color.WHITE
	bottom.modulate.a = 1.0
	var aw: int = it.get("awaken", 0)
	corner.text = ("+%d" % it["level"] if it["level"] > 0 else "") + (" ✦%d" % aw if aw > 0 else "")
	var equipped: int = state.equipped[slot]
	badge.text = "E" if equipped == rank else ""
	if rank < Balance.RANKS - 1:
		set_bar(float(it["count"]) / Balance.MERGE_COST, "%d/%d" % [it["count"], Balance.MERGE_COST])
	else:
		set_bar(-1.0)
	var better := equipped < 0 or Armory.effect_of(state, slot, rank) > Armory.effect_of(state, slot, equipped)
	dot.visible = Armory.can_merge(state, slot, rank) or better
	set_frame(c.darkened(0.78), c, 3)
