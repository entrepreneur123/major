extends Node
## Dev tool (--tool=ui_sheet) for looking at the screens:
##   --ui-kill=T        the hero takes a lethal hit at real time T (death -> the result screen, without
##                      waiting for a formation to do it)
##   --ui-art[=PAGE]    cover the game with a white sheet of every card picture (CardArt) with its
##                      name under it: PAGE = stat | prism | legacy | trait | job (default: all on one sheet)
##   --ui-label         print once where the HUD says the round's number is (Hud.stage_label_pos(), canvas
##                      px) and tick the label there
##   --ui-hp=FRAC       from real time 1.5 the hero's HP is held at FRAC of the maximum and a shield of a
##                      quarter of it is up (the HUD's low-health bar and its shield strip)
##   --ui-say=KIND      at real time 2.0: KIND = frenzy | toast sends that notice to the HUD
## Add --shots=DIR --shot-at=1 to save a PNG.

var _kill_at: float = -1.0
var _page: String = ""
var _layer: CanvasLayer = null
var _paint: Painter = null
var _cells: Array[Dictionary] = []        # {"card": Dictionary, "name": String}
var _t: float = 0.0
var _label: bool = false
var _hp_hold: float = -1.0
var _say: String = ""


class Painter extends Control:
	var tool_node: Node
	func _draw() -> void:
		tool_node.call(&"_paint_sheet", self)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if G.args.has("ui-kill"):
		_kill_at = float(G.args.get("ui-kill", "3"))
	_label = G.args.has("ui-label")
	if G.args.has("ui-hp"):
		_hp_hold = clampf(float(G.args.get("ui-hp", "0.2")), 0.01, 1.0)
	_say = String(G.args.get("ui-say", ""))
	if G.args.has("ui-art"):
		_page = String(G.args.get("ui-art", ""))
		if _page in ["", "true", "1"]:
			_page = "all"


func _process(delta: float) -> void:
	_t += delta
	if _kill_at >= 0.0 and G.rt >= _kill_at and G.player != null and not G.player.dead:
		_kill_at = -1.0
		var p: Player = G.player
		G.cheat_invincible = false
		p.hp = 0.0
		p.call(&"_die")
	if _hp_hold > 0.0 and G.rt >= 1.5 and G.player != null and not G.player.dead:
		var hero: Player = G.player
		hero.hp = hero.max_hp * _hp_hold
		hero.shield = hero.max_hp * 0.25
	if _say != "" and G.rt >= 2.0 and G.ui != null:
		match _say:
			"toast":
				G.ui.call(&"toast", "새로고침을 모두 썼다")
			"frenzy":
				G.ui.call(&"banner", &"frenzy", {})
		_say = ""
	if _label and G.rt >= 1.0 and G.ui != null:
		_label = false
		var hud: Variant = G.ui.get(&"hud")
		if hud is Control and (hud as Control).has_method(&"stage_label_pos"):
			print("UI label pos: %s (canvas %s)" % [(hud as Control).call(&"stage_label_pos"), G.ui.get(&"size")])
			if (hud as Control).has_method(&"tick_stage_label"):
				(hud as Control).call(&"tick_stage_label")
		else:
			print("UI label pos: the HUD has no stage_label_pos()")
	if _page != "" and _layer == null and G.rt >= 0.3 and G.player != null and G.dir != null:
		_open_sheet()
	if _paint != null:
		_paint.queue_redraw()


func _open_sheet() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	var bg := ColorRect.new()
	bg.color = Pal.LIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(bg)
	_paint = Painter.new()
	_paint.tool_node = self
	_paint.material = Ink.mat()
	_paint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_paint)
	var deck: Deck = G.dir.deck
	var p: Player = G.player
	var want := _page
	if want == "all" or want == "job":
		for jid in JobDB.playable():
			_add(deck.debug_card("job:%s" % jid, p))
		for jid in JobDB.playable():
			var j := JobDB.create(jid)
			_cells.append({"card": {"kind": "awaken", "job_id": jid, "name": j.awaken_name}, "name": j.awaken_name})
	# (a sheet of trait / legacy pictures: --jobs=chain,ninja, seven at most, Brush holds no more books at once)
	var some := JobDB.playable()
	if G.args.has("jobs"):
		some = some.filter(func(id: StringName) -> bool: return String(id) in String(G.args.jobs).split(","))
	if want == "all" or want == "legacy":
		for jid in some:
			var j2 := JobDB.create(jid)
			for entry: Dictionary in j2.legacies():
				_cells.append({"card": {"kind": "legacy", "id": "legacy:%s:%s" % [jid, entry.id], "job_id": jid, "name": entry.name}, "name": String(entry.name)})
	if want == "all" or want == "trait":
		for jid in some:
			for tr: Dictionary in JobDB.create(jid).traits():
				_cells.append({"card": {"kind": "trait", "id": "trait:%s:%s" % [jid, tr.id], "job_id": jid, "name": tr.name, "build": tr.get("build", "")}, "name": String(tr.name)})
	if want == "all" or want == "stat":
		for c: Dictionary in Deck.cards():
			_add(deck.debug_card("stat:%s:%d" % [c.id, 0], p))
	if want == "all" or want == "prism":
		for d: Dictionary in Prisms.LIST:
			_add(deck.debug_card("prism:%s" % d.id, p))
	print("UI art sheet: %d pictures (%s)" % [_cells.size(), want])


func _add(card: Dictionary) -> void:
	if not card.is_empty():
		_cells.append({"card": card, "name": String(card.get("name", ""))})


func _paint_sheet(ci: CanvasItem) -> void:
	var art: Script = load("res://src/ui/card_art.gd") if ResourceLoader.exists("res://src/ui/card_art.gd") else null
	var cv: Vector2 = (ci as Control).size
	var cols := 4 if _cells.size() <= 16 else 6
	var cw := (cv.x - 32.0) / cols
	var ch := cw + 34.0
	for i in _cells.size():
		var cell: Dictionary = _cells[i]
		var x := 16.0 + cw * (i % cols)
		var y := 16.0 + ch * (i / cols)
		var r := Rect2(x + 6.0, y + 6.0, cw - 12.0, cw - 12.0)
		if art != null:
			art.call(&"draw", ci, r, cell.card, false, _t)
		UiKit.text(ci, x + cw * 0.5, y + cw - 2.0, String(cell.name), 20, Pal.DARK, false, UiKit.C)
