extends Node
## Dev tool: `--tool=formation_sheet`. Shows and exports the DESIGNED FORMATIONS (src/stages/formations.gd).
##
##   --sheet-json=PATH     write every stage (warm-up + 1 … N, fully resolved: posts, rows, arrival and
##                         release times, debuts, head-counts, the design lint) as JSON, then quit.
##                         tools/formation_sheet.py turns that file into one PNG sheet of all stages:
##                           python3 tools/formation_sheet.py PATH out.png
##   --sheet-stage=N       draw a diagram of stage N over the game (0 = the warm-up): the court, the
##                         midline, the hero's mark and every unit of every wave with its kind label.
##                         Use it with --gfx and --shots=DIR --shot-at=0.5 (add --noui for a bare frame).
##   --sheet-lint          print the design lint and a one-line summary per stage, then quit.
##   --sheet-trace         while the game runs, print one line whenever the stage, the phase or the wave
##                         changes: "TRACE rt=… t=… frame=… stage=… phase=… wave=…/… alive=… posted=… hero=(x, y)".
##                         rt is the real clock --rec-at / --shot-at use, so a transition can be recorded exactly.
##                         At the end of a stage: "TRACE-HEAD stage=… over=N of M body-frames, worst=… px (kind)"
##                         = how often a fightable body stood with its head over the court's top line.
##
## The real thing is one flag away as well: `--stage=N --idle --invincible --shots=... --shot-at=1.2`
## is the opening frame of stage N as the player sees it.

const WAVE_TINT := [1.0, 0.55, 0.3]      # how dark each wave's marks are drawn (wave 1 = solid)
const SHORT := {
	&"slime": "꿀", &"grunt": "냄", &"slinger": "돌", &"charger": "소", &"bomber": "조", &"shield": "문",
	&"splitter": "셋", &"mite": "막", &"shaman": "중", &"sniper": "꺽", &"stalker": "뒤", &"mortar": "포",
	&"bannerman": "응", &"brute": "형",
	&"gnat": "앵", &"pigeon": "닭", &"sneezer": "코", &"frog": "메", &"roller": "콩", &"hen": "꼬", &"chick": "삐", &"crab": "게",
	&"drummer": "쿵", &"thief": "도", &"cactus": "건", &"roly": "칠", &"mole": "땅", &"cloud": "구", &"squid": "먹", &"healer": "약",
	&"pinwheel": "바", &"bulb": "전", &"sumo": "씨", &"train": "기", &"eye": "뭘", &"monkey": "원", &"band": "고",
}

var _stage: int = -1
var _layer: CanvasLayer = null
var _board: Control = null
var _form: Dictionary = {}
var _trace: bool = false
var _last: Array = [-1, -1, -1]
var _head_all: int = 0
var _head_n: int = 0
var _head_worst: float = 0.0
var _head_kind: StringName = &""


func _ready() -> void:
	var quit := false
	if G.args.has("sheet-json"):
		var path: String = G.args["sheet-json"]
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			push_error("formation_sheet: cannot write %s" % path)
		else:
			f.store_string(JSON.stringify(Formations.export_data(), "\t"))
			f.close()
			print("formation_sheet: wrote %s (%d stages)" % [path, Formations.count()])
		quit = true
	if G.args.has("sheet-lint") or quit:
		_print_lint()
		quit = true
	if G.args.has("sheet-trace"):
		_trace = true
		quit = false
	if G.args.has("sheet-stage"):
		_stage = int(G.args["sheet-stage"])
		_form = Formations.warmup() if _stage <= 0 else Formations.stage(_stage)
		_layer = CanvasLayer.new()
		_layer.layer = 90
		add_child(_layer)
		_board = Control.new()
		_board.set_anchors_preset(Control.PRESET_FULL_RECT)
		_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.draw.connect(_draw_board)
		_layer.add_child(_board)
		quit = false
	if quit:
		get_tree().quit()


func _process(_delta: float) -> void:
	if not _trace or G.dir == null or G.world == null:
		return
	var d: Director = G.dir
	# head room: how often, and by how much, a body that can be fought stands with its head over the
	# court's top line (Enemy.head_line) — summed per stage, printed when the stage ends
	for e: Enemy in G.world.enemies:
		if e.state == &"spawn" or (e.posted and e.arrival != &""):
			continue
		_head_all += 1
		var over := e.head_line() - e.position.y
		if over > 1.0:
			_head_n += 1
			if over > _head_worst:
				_head_worst = over
				_head_kind = e.kind
	if d.stage == int(_last[0]) and d.phase == int(_last[1]) and d.wave == int(_last[2]):
		return
	if d.stage != int(_last[0]) and _head_all > 0:
		print("TRACE-HEAD stage=%d over=%d of %d body-frames, worst=%d px (%s)" % [int(_last[0]), _head_n, _head_all, int(_head_worst), _head_kind])
		_head_all = 0
		_head_n = 0
		_head_worst = 0.0
		_head_kind = &""
	_last = [d.stage, d.phase, d.wave]
	var pp: Vector2 = G.world.player.position
	print("TRACE rt=%.2f t=%.2f frame=%d stage=%d phase=%s wave=%d/%d alive=%d posted=%d hero=(%d, %d)" % [
		G.rt, G.t, G.frame, d.stage, Director.Phase.keys()[d.phase], d.wave, d.waves, G.world.alive_count(), G.world.posted_count(), int(pp.x), int(pp.y)])


func _print_lint() -> void:
	for n in range(0, Formations.count() + 1):
		var f := Formations.warmup() if n == 0 else Formations.stage(n)
		var parts: Array[String] = []
		var f_waves: Array = f.waves
		for w: Dictionary in f_waves:
			var counts := {}
			var w_units: Array = w.units
			for u: Dictionary in w_units:
				counts[u.kind] = int(counts.get(u.kind, 0)) + 1
			var txt := ""
			for k: StringName in counts:
				txt += "%s%d " % [SHORT.get(k, "?"), int(counts[k])]
			parts.append("[%s %s]" % [w.arrive, txt.strip_edges()])
		print("SHEET %2d %s total=%d peak=%d  %s  — %s" % [n, "B" if f.boss else " ", Formations.total(f), Formations.peak(f), " ".join(PackedStringArray(parts)), f.idea])
	var bad := Formations.problems()
	for line in bad:
		print("SHEET-LINT ", line)
	print("SHEET-LINT %d problem(s)" % bad.size())


# --- the in-game diagram -----------------------------------------------------------------------------------

func _draw_board() -> void:
	var ci := _board
	var vs := ci.get_viewport_rect().size
	ci.draw_rect(Rect2(Vector2.ZERO, vs), Pal.LIGHT)
	var font := G.font_bold
	var head := G.font_black
	var title := "몸풀기" if _stage <= 0 else "스테이지 %d%s" % [_stage, "  (보스 자리)" if _form.boss else ""]
	ci.draw_string(head, Vector2(28, 54), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Pal.DARK)
	ci.draw_string(font, Vector2(28, 86), String(_form.idea), HORIZONTAL_ALIGNMENT_LEFT, vs.x - 56.0, 20, Pal.DARK)
	# the court, fitted under the header
	var a := Cfg.VIEW                    # the whole screen: the field has no box any more
	var top := 150.0
	var k := minf((vs.x - 60.0) / a.size.x, (vs.y - top - 70.0) / a.size.y)
	var org := Vector2(vs.x * 0.5, top) - a.position * k - Vector2(a.size.x * 0.5 * k, 0.0)
	var court := Rect2(org + a.position * k, a.size * k)
	ci.draw_rect(court, Pal.DARK, false, 3.0)
	ci.draw_line(Vector2(court.position.x, org.y), Vector2(court.end.x, org.y), Pal.DARK, 2.0)
	# the hero's mark
	var hm := org + Cfg.PLAYER_START * k
	ci.draw_arc(hm + Vector2(0, -52.0 * k), 11.0 * k, 0.0, TAU, 20, Pal.DARK, 2.5, true)
	ci.draw_line(hm + Vector2(0, -41.0 * k), hm + Vector2(0, -14.0 * k), Pal.DARK, 2.5, true)
	ci.draw_line(hm + Vector2(0, -14.0 * k), hm + Vector2(-10.0 * k, 0), Pal.DARK, 2.5, true)
	ci.draw_line(hm + Vector2(0, -14.0 * k), hm + Vector2(10.0 * k, 0), Pal.DARK, 2.5, true)
	ci.draw_line(hm + Vector2(-12.0 * k, -30.0 * k), hm + Vector2(12.0 * k, -30.0 * k), Pal.DARK, 2.5, true)
	var f_waves: Array = _form.waves
	var legend := ""
	for wi in f_waves.size():
		var w: Dictionary = f_waves[wi]
		var tone := Pal.DARK.lerp(Pal.LIGHT, 1.0 - float(WAVE_TINT[mini(wi, WAVE_TINT.size() - 1)]))
		var w_units: Array = w.units
		for u: Dictionary in w_units:
			var kind: StringName = u.kind
			var p := org + Vector2(float(u.x), float(u.y)) * k
			var r := maxf(_radius(kind) * k * (1.45 if u.get("champ", false) else 1.0), 13.0)
			if Formations.is_walk(u.arrive):
				var from := org + Formations.entry(Vector2(float(u.x), float(u.y)), u.arrive) * k
				ci.draw_line(from, p, tone, 2.0, true)
			if wi == 0:
				ci.draw_circle(p, r, tone)
			else:
				ci.draw_circle(p, r, Pal.LIGHT)
				ci.draw_arc(p, r, 0.0, TAU, 28, tone, 3.0, true)
			if u.has("elite") or u.get("champ", false):
				ci.draw_arc(p, r + 5.0, 0.0, TAU, 28, Pal.DANGER, 2.5, true)
			var label: String = SHORT.get(kind, "?")
			var size := 17
			var w_txt := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			ci.draw_string(font, p + Vector2(-w_txt * 0.5, 6.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Pal.LIGHT if wi == 0 else Pal.DARK)
		var nxt := "끝" if wi == f_waves.size() - 1 else "다음: %d 남음 / %.0f초" % [int(w.left), float(w.time)]
		legend += "%d파 %s %d  (%s)    " % [wi + 1, _arrive_name(w.arrive), w_units.size(), nxt]
	ci.draw_string(font, Vector2(28, 118), legend.strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, vs.x - 56.0, 16, Pal.DARK)
	ci.draw_string(font, Vector2(28, vs.y - 26.0), "총 %d · 동시 최대 %d" % [Formations.total(_form), Formations.peak(_form)], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Pal.DARK)


static func _radius(kind: StringName) -> float:
	match kind:
		&"brute", &"sumo":
			return 40.0
		&"splitter":
			return 30.0
		&"charger", &"mortar":
			return 26.0
	return 20.0


static func _arrive_name(a: StringName) -> String:
	match a:
		Formations.STAND:
			return "대기"
		Formations.DROP:
			return "낙하"
		Formations.SIDES:
			return "양옆"
		Formations.LEFT:
			return "왼쪽"
		Formations.RIGHT:
			return "오른쪽"
		Formations.TOP:
			return "위"
		Formations.BOTTOM:
			return "아래"
	return String(a)
