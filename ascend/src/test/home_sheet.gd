extends Node
## Dev tool: how every job makes his two gestures on the home screen (HomeHero, without a player): seven moments of each.
##   RES=1400x1300 run.sh 60 --gfx -- --nosave --fixed --tool=home_sheet --hs-from=0 --hs-out=FILE.png

const ROW := 250.0
const AT: Array[float] = [0.08, 0.22, 0.36, 0.5, 0.64, 0.78, 0.92]


class Page extends Control:
	var ids: Array[StringName] = []

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 3000, 3000), Color("f6ecd9"))
		for r in ids.size():
			for g in 2:
				var h := HomeHero.new()
				h.wear(ids[r])
				h.step(0.3)
				h.gesture(h.job.open_clip() if g == 0 else h.job.win_clip())
				for i in AT.size():
					if h.act.is_empty():
						continue
					h._act_t = AT[i] * float(h.act.dur)
					HomeHero.pose_at(h.act, AT[i], h._pose)
					Rig.solve(h._pose, h._j, 1.0, -1.0)
					h.paint(self, Vector2(70.0 + (g * 7 + i) * 98.0, ROW * (r + 1) - 24.0), 1.0, 0.4)
				h.free()
			UiKit.text(self, 8.0, ROW * r + 6.0, String(ids[r]), 20, UiKit.INK)


func _ready() -> void:
	await get_tree().create_timer(0.6).timeout
	var from := int(G.args.get("hs-from", "0"))
	var p := Page.new()
	p.material = Ink.mat()
	p.z_index = 4000
	for id in JobDB.playable().slice(from, from + 5):
		p.ids.append(id)
	var l := CanvasLayer.new()
	l.layer = 90
	add_child(l)
	l.add_child(p)
	for i in 30:
		p.queue_redraw()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(String(G.args.get("hs-out", "user://home_sheet.png")))
	get_tree().quit()
