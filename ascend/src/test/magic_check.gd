extends "res://src/test/job_kit.gd"
## 마술사: every number of the job measured in the real fight. Run: jkit magic magic_check

const Magic := preload("res://src/jobs/magic.gd")
const Look := preload("res://src/jobs/magic_look.gd")
const Cards := preload("res://src/jobs/magic_cards.gd")

const AT := Vector2(210.0, 0.0)            # where the body of a check stands, seen from him
const B := [&"magic_b1", &"magic_b2", &"magic_b3"]


func job_id() -> StringName:
	return &"magic"


func rows() -> Array:
	return [["base", _base], ["faces", _faces], ["deck", _deck], ["skill", _skill], ["tricks", _tricks], ["beasts", _beasts], ["hat", _hat], ["form", _form],
		["twice", _twice], ["line", _line], ["club", _club], ["heart", _heart], ["four", _four], ["more", _more], ["hide", _hide], ["seven", _seven],
		["save", _save], ["legs", _legs]]


func me() -> Magic:
	return p.job as Magic


## The next card to fly is this one (`two` = after another of the same suit). Never a seventh.
func deal(face: int, two: bool = false) -> void:
	var j := me()
	for n in range(1, 4000):
		if Magic._face_of(j._seed, n) == face and (Magic._face_of(j._seed, n - 1) == face) == two and (n + 1) % 7 != 0:
			j._set_dealt(float(n))
			return


## The next thing out of the hat is this one.
func trick(t: int) -> void:
	var j := me()
	j._last = (t + 1) % 3
	var o := 3 - t - j._last
	for c in 200:
		if (Magic._mix(j._seed + 7, c) % 2 == 0) == (t < o):
			j._casts = c
			return


func word(on: bool) -> String:
	return "with it" if on else "without it"


## One card of this face at a body `AT` him, everything it did.
func one(face: int, two: bool = false, step: int = 0) -> void:
	deal(face, two)
	await swing(step)
	await run(0.8)


func stop_of(tag: StringName) -> float:
	for h in hits:
		if h.tag == tag:
			return h.stun
	return 0.0


# ---- the job itself --------------------------------------------------------------------------------------------------

func _base() -> void:
	for step in 2:
		fresh()
		hold_hero = true
		post(HOME + AT)
		await one(Look.HEART, false, step)
		check("base", "basic %d: one card, 100%%" % (step + 1), 1.0, dealt(B[step], true))
	fresh()
	hold_hero = true
	post(HOME + AT)
	deal(Look.HEART)
	var was := me()._dealt
	await swing(2)
	await run(0.6)
	check("base", "basic 3: three cards", 3.0, float(me()._dealt - was))
	check("base", "... all three on a lone body", 3.0, float(count(&"magic_b3")))
	fresh()
	hold_hero = true
	var far := post(HOME + Vector2(p.engage_reach() + 10.0, 0.0))
	auto()
	await run(1.2)
	yes("base", "he throws at a body %d px away" % int(p.engage_reach()), not hits.is_empty() and is_instance_valid(far))


func _faces() -> void:
	# spade: everybody in line
	fresh()
	hold_hero = true
	for i in 4:
		post(HOME + Vector2(120.0 + 70.0 * float(i), 0.0))
	await one(Look.SPADE)
	check("faces", "spade: four in line, four hits", 4.0, float(count(&"magic_b1")))
	check("faces", "... for 100% each", 4.0, dealt(&"magic_b1", true))
	# the others stop at the first
	for f: int in [Look.CLUB, Look.DIAMOND, Look.HEART]:
		fresh()
		hold_hero = true
		for i in 4:
			post(HOME + Vector2(120.0 + 110.0 * float(i), 0.0))
		await one(f)
		check("faces", "face %d stops at the first" % f, 1.0, float(count(&"magic_b1")))
		check("faces", "face %d hits for" % f, 1.6 if f == Look.DIAMOND else 1.0, dealt(&"magic_b1"))
		check("faces", "face %d stuns for" % f, 0.4 if f == Look.HEART else 0.0, stop_of(&"magic_b1"))
	# club: 45 % round the spot
	fresh()
	hold_hero = true
	post(HOME + AT)
	post(HOME + AT + Vector2(60.0, 30.0))
	var off := post(HOME + AT + Vector2(0.0, 130.0))
	await one(Look.CLUB)
	check("faces", "club: the body and the one beside it", 2.0, float(count(&"magic_club")))
	check("faces", "... for 45%", 0.45, dealt(&"magic_club"))
	var far := 0
	for h in hits:
		far += 1 if h.e == off else 0
	check("faces", "... not one 130 px off", 0.0, float(far))
	# bosses and elites barely stop
	fresh()
	hold_hero = true
	var boss := post(HOME + AT)
	boss.is_boss = true
	boss.stun_t = 0.0
	await one(Look.HEART)
	yes("faces", "heart: a boss stops for less than 0.15 s", float(hits[0].stunned) <= 0.15)
	fresh()
	hold_hero = true
	var champ := post(HOME + AT)
	champ.is_champ = true
	champ.stun_t = 0.0
	await one(Look.HEART)
	check("faces", "heart: a leader stops for 0.12 s", 0.12, float(hits[0].stunned), 0.01)


## The deck: all four faces about as often, the fan tells the truth, the same run deals the same cards.
func _deck() -> void:
	fresh()
	var j := me()
	var n := [0, 0, 0, 0]
	var pairs := 0
	for s: int in [j._seed, 11, 902100]:
		for i in 1000:
			var f := Magic._face_of(s, i)
			n[f] += 1
			pairs += 1 if f == Magic._face_of(s, i + 1) else 0
	for f in 4:
		check("deck", "3000 cards: share of face %d" % f, 0.25, float(n[f]) / 3000.0, 0.03)
	check("deck", "same face twice in a row", 0.25, float(pairs) / 3000.0, 0.03)
	hold_hero = true
	post(HOME + AT)
	var told := true
	for i in 6:
		var want := j.next_face()
		await swing(0)
		await run(0.1)
		told = told and Magic._face_of(j._seed, j._dealt - 1) == want
	yes("deck", "six cards: each was the one the fan showed", told)


func _skill() -> void:
	fresh()
	hold_hero = true
	for i in 3:
		post(HOME + Vector2(130.0 + 40.0 * float(i), 0.0))
	var seen: Array[int] = []
	var twice := false
	for i in 9:
		p.cd_skill.reset()
		await cast()
		await finish()
		await run(0.7)
		twice = twice or (not seen.is_empty() and seen[-1] == me()._last)
		seen.append(me()._last)
	yes("skill", "nine casts: never the same twice in a row", not twice)
	for i in 40:                            # (nine alone leave one out in 1 of 130 runs)
		seen.append(me()._pick_trick(p))
	yes("skill", "... and all three come: %s" % str(seen.slice(0, 12)), seen.has(0) and seen.has(1) and seen.has(2))
	p.cd_skill.reset()
	await cast()
	await run(0.05)
	check("skill", "cooldown (s)", 9.0, p.cd_skill.left(), 0.02)
	fresh()
	await cast()
	await run(0.3)
	check("skill", "nobody there: it is not spent", 0.0, p.cd_skill.left())
	fresh()
	hold_hero = true
	post(HOME + Vector2(330.0, 0.0))
	var paper := 0
	for i in 6:
		p.cd_skill.reset()
		await cast()
		await finish()
		paper += 1 if me()._last == Magic.T_PAPER else 0
	check("skill", "nobody near: no streamers in six casts", 0.0, float(paper))


func _tricks() -> void:
	fresh()
	hold_hero = true
	for i in 3:
		post(HOME + Vector2(130.0 + 60.0 * float(i), 0.0))
	trick(Magic.T_BIRDS)
	await cast()
	await finish()
	await run(0.7)
	check("tricks", "six birds", 6.0, float(count(&"magic_bird")))
	check("tricks", "a bird", Magic.BIRD_MULT, dealt(&"magic_bird"))
	var on := {}
	for h in hits:
		on[h.e] = int(on.get(h.e, 0)) + 1
	check("tricks", "... two for each of three bodies", 3.0, float(on.size()))
	fresh()
	hold_hero = true
	post(HOME + Vector2(-150.0, 0.0))
	for i in 3:
		post(HOME + Vector2(200.0 + 40.0 * float(i), 20.0)).stun_t = 0.0
	post(HOME + Vector2(230.0, 220.0))
	trick(Magic.T_RABBIT)
	await cast()
	await finish()
	await run(0.7)
	check("tricks", "the rabbit lands on the three", 3.0, float(count(&"magic_rabbit")))
	check("tricks", "... for", Magic.RAB_MULT, dealt(&"magic_rabbit"))
	fresh()
	hold_hero = true
	var one_body := post(HOME + AT)
	one_body.stun_t = 0.0
	trick(Magic.T_RABBIT)
	await cast()
	while hits.is_empty() and p.acting():
		await run(0.01)
	await run(0.02)
	check("tricks", "they stand still for (s)", Magic.RAB_STUN, one_body.stun_t, 0.09)
	fresh()
	hold_hero = true
	for a in 5:
		post(HOME + Vector2(150.0, 0.0).rotated(TAU * float(a) / 5.0))
	post(HOME + Vector2(260.0, 40.0))
	trick(Magic.T_PAPER)
	await cast()
	await finish()
	check("tricks", "streamers: the five round him", 5.0, float(count(&"magic_paper")))
	check("tricks", "... for", Magic.PAPER_MULT, dealt(&"magic_paper"))
	fresh()
	hold_hero = true
	var free := dummy(HOME + Vector2(150.0, 0.0), &"grunt")
	trick(Magic.T_PAPER)
	await cast()
	await finish()
	await run(0.3)
	yes("tricks", "... they are pushed back (%d px)" % int(free.position.x - HOME.x - 150.0), free.position.x > HOME.x + 175.0)
	# one just outside their ring does not call them: a trick is never wasted
	fresh()
	hold_hero = true
	var rim := post(HOME)
	rim.position.x = HOME.x + me()._paper_r(p) + rim.radius + 10.0
	pins[rim] = rim.position
	var wasted := 0
	for i in 8:
		p.cd_skill.reset()
		hits.clear()
		await cast()
		await finish()
		await run(0.8)
		wasted += 1 if hits.is_empty() else 0
	check("tricks", "one body 10 px outside the streamers: casts for nothing", 0.0, float(wasted))
	# what lands late still belongs to its own cast, whatever he has cast since
	fresh(["legacy:chain:storm"])
	hold_hero = true
	post(HOME + AT)
	var ids := {}
	p.on(&"hit", func(h: Hit, _e: Enemy) -> void:
		if h.tag == &"magic_bird":
			ids[h.cast_id] = true, &"kit")
	trick(Magic.T_BIRDS)
	var mine := p.cast_id + 1
	await cast()
	await run(0.62)
	await cast(&"sub")
	await finish()
	await run(0.6)
	yes("tricks", "six birds, another skill cast meanwhile: one cast (%s, cast %d)" % [str(ids.keys()), mine], ids.keys() == [mine] and p.cast_id > mine)


## Who comes out of the hat: every cast another breed, every kind of bird in a flock, and nobody in the enemy's red or in gold.
func _beasts() -> void:
	fresh()
	var n := Cards.new()
	var was := -1
	var twice := 0
	var breeds := {}
	for i in 60:
		n.send_rabbit(HOME, func(_was: Vector2) -> Vector2: return HOME + AT, 1.0, 1)
		twice += 1 if n._l_breed == was else 0
		was = n._l_breed
		breeds[was] = true
	check("beasts", "60 rabbits: the same breed twice in a row", 0.0, float(twice))
	check("beasts", "... breeds seen", float(Cards.Look.BREEDS), float(breeds.size()))
	var e := post(HOME + AT)
	var kinds := {}
	for i in 6:
		n.send_bird(HOME, Vector2.UP, e, 1.0, 0.0)
		kinds[n._b_kind[i]] = true
	check("beasts", "kinds of birds in a flock of six", float(Cards.Look.BIRDS), float(kinds.size()))
	n.free()
	var bad := 0
	for c: Color in Cards.Look.BREED_COL + Cards.Look.BIRD_COL:
		var hue := c.h * 360.0
		bad += 1 if c == Pal.GOLD or (c.s > 0.12 and (hue > 317.0 or hue < 37.0)) else 0
	check("beasts", "coats in the red range or in gold", 0.0, float(bad))


## The hat finds his head again by itself, whatever cuts the trick short.
func _hat() -> void:
	fresh()
	hold_hero = true
	post(HOME + AT)
	await cast()
	await run(0.3)
	me()._hat_place(p, p.j)
	var seat := p.j.p[Rig.J_HEAD]
	yes("hat", "in his hand while he taps it", me()._h_o.distance_to(seat) > 20.0)
	p.cancel_action()
	G.fx.clear()
	await run(0.5)
	me()._hat_place(p, p.j)
	seat = p.j.p[Rig.J_HEAD]
	yes("hat", "cut short: half a second later it is on his head", me()._h_o.distance_to(seat) < 12.0)
	p.cd_skill.reset()
	await cast()
	await finish()
	await run(0.3)
	me()._hat_place(p, p.j)
	yes("hat", "after a whole trick too", me()._h_o.distance_to(p.j.p[Rig.J_HEAD]) < 12.0)
	for awake: bool in [false, true]:
		fresh([], awake)
		var tall := 0.0
		for i in 40:                 # he breathes: the highest point of the hat's line over two seconds
			await run(0.05)
			me()._hat_place(p, p.j)
			var fw := Magic._hat_fw(me()._h_up)
			for q in (Look.TALL_U if awake else Look.CROWN_U):
				tall = maxf(tall, -(me()._h_o + fw * q.x + me()._h_up * q.y).y + 0.8)
		yes("hat", "from the ground to the top %d px %s" % [int(tall), "awakened" if awake else ""], tall < (140.0 if awake else 126.0))
	# another job's skill cuts in while the hat is in his hand, on its way back and over his head
	for at: float in [0.3, 0.62, 1.1]:
		fresh(["hide", "legacy:chain:storm"])
		hold_hero = true
		post(HOME + AT)
		await cast()
		await run(at)
		if p.acting():
			p.cancel_action()
		p.stun_t = 0.0
		p.cd_sub.reset()
		await cast(&"sub")
		await run(0.1)
		yes("hat", "%.2f s into the trick: the other skill runs" % at, p.acting() and p.act.get("kind", &"") == &"sub")
		await finish()
		await run(2.6)
		me()._hat_place(p, p.j)
		yes("hat", "... and the hat is on his head after it", me()._h_o.distance_to(p.j.p[Rig.J_HEAD]) < 12.0)


func _form() -> void:
	for awake: bool in [true, false]:
		var n := "awakened" if awake else "before it"
		fresh([], awake)
		hold_hero = true
		post(HOME + AT)
		var was := me()._dealt
		await swing(2)
		await run(0.6)
		check("form", "%s: cards of the third basic" % n, 5.0 if awake else 3.0, float(me()._dealt - was))
		fresh([], awake)
		hold_hero = true
		for i in 3:
			post(HOME + Vector2(130.0 + 40.0 * float(i), 0.0))
		trick(Magic.T_BIRDS)
		var c := me()._casts
		await cast()
		await finish()
		await run(0.8)
		check("form", "%s: tricks per cast" % n, 2.0 if awake else 1.0, float(me()._casts - c))
		check("form", "%s: birds" % n, 6.0, float(count(&"magic_bird")))
		yes("form", "%s: another one with them" % n, (count(&"magic_rabbit") + count(&"magic_paper") > 0) == awake)


# ---- the eight job-only augments ----------------------------------------------------------------------------------------

func _twice() -> void:
	for on: bool in [true, false]:
		var cards: Array = ["twice"] if on else []
		for f: int in [Look.SPADE, Look.CLUB, Look.DIAMOND, Look.HEART]:
			fresh(cards)
			hold_hero = true
			post(HOME + AT)
			await one(f, true)
			await run(0.5)
			match f:
				Look.SPADE: check("twice", "spade %s: hits on the way out and back" % word(on), 2.0 if on else 1.0, float(count(&"magic_b1")))
				Look.CLUB: check("twice", "club %s" % word(on), 0.9 if on else 0.45, dealt(&"magic_club"))
				Look.DIAMOND: check("twice", "diamond %s" % word(on), 2.2 if on else 1.6, dealt(&"magic_b1"))
				_: check("twice", "heart %s (s)" % word(on), 0.8 if on else 0.4, stop_of(&"magic_b1"))
	fresh(["twice"])
	hold_hero = true
	post(HOME + AT)
	await one(Look.DIAMOND, false)
	check("twice", "another face before it: nothing", 1.6, dealt(&"magic_b1"))


func _line() -> void:
	for on: bool in [true, false]:
		fresh(["line"] if on else [])
		hold_hero = true
		for i in 4:
			post(HOME + Vector2(120.0 + 70.0 * float(i), 0.0))
		await one(Look.SPADE)
		var xs: Array[float] = []
		for h in hits:
			xs.append(float(h.x))
		check("line", "the second body %s" % word(on), 1.0 + Magic.TR_LINE if on else 1.0, xs[1])
		check("line", "the fourth body %s" % word(on), 1.0 + Magic.TR_LINE * 3.0 if on else 1.0, xs[3])


func _club() -> void:
	for on: bool in [true, false]:
		fresh(["club"] if on else [])
		hold_hero = true
		post(HOME + AT)
		var by := post(HOME + AT + Vector2(0.0, 126.0))
		await one(Look.CLUB)
		var got := 0.0
		for h in hits:
			if h.e == by:
				got += float(h.x)
		check("club", "one 126 px away %s" % word(on), Magic.TR_CLUB_MULT if on else 0.0, got)


func _heart() -> void:
	for on: bool in [true, false]:
		fresh(["heart"] if on else [])
		hold_hero = true
		var a := post(HOME + AT)
		var b := post(HOME + AT + Vector2(90.0, 20.0))
		a.stun_t = 0.0
		b.stun_t = 0.0
		deal(Look.HEART)
		p.cancel_action()
		p.start_action(p.job.basic(p, 0))
		while hits.is_empty() and p.acting():
			await run(0.01)
		check("heart", "the body it hit %s (s)" % word(on), Magic.TR_HEART if on else Magic.HEART_T, stop_of(&"magic_b1"))
		check("heart", "the one beside it %s (s)" % word(on), Magic.TR_HEART if on else 0.0, b.stun_t, 0.05)
		await finish()


func _four() -> void:
	for on: bool in [true, false]:
		fresh(["four"] if on else [])
		hold_hero = true
		for i in 3:
			post(HOME + Vector2(120.0 + 95.0 * float(i), 0.0))
		await cast()
		await finish()
		await run(0.8)
		check("four", "the fan shows it %s" % word(on), 1.0 if on else 0.0, 1.0 if me().next_face() == Look.FOUR else 0.0)
		hits.clear()
		if not on:
			continue
		await swing(0)
		await run(0.6)
		check("four", "goes through all three", 3.0, float(count(&"magic_b1")))
		check("four", "each for 160%", 4.8, dealt(&"magic_b1", true))
		check("four", "each stops for (s)", 0.4, stop_of(&"magic_b1"))
		yes("four", "a burst on the first", count(&"magic_club") >= 1)
		for i in Magic.TR_FOUR - 1:
			yes("four", "the next card too", me().next_face() == Look.FOUR)
			await swing(0)
		yes("four", "no more than three cards", me().next_face() != Look.FOUR)


func _more() -> void:
	for on: bool in [true, false]:
		var cards: Array = ["more"] if on else []
		fresh(cards)
		hold_hero = true
		post(HOME + AT)
		trick(Magic.T_BIRDS)
		await cast()
		await finish()
		await run(0.8)
		check("more", "birds %s" % word(on), 8.0 if on else 6.0, float(count(&"magic_bird")))
		fresh(cards)
		hold_hero = true
		post(HOME + AT)
		trick(Magic.T_RABBIT)
		await cast()
		await finish()
		await run(1.2)
		check("more", "rabbit landings %s" % word(on), 2.0 if on else 1.0, float(count(&"magic_rabbit")))
		check("more", "rabbit in all %s" % word(on), Magic.RAB_MULT * (1.6 if on else 1.0), dealt(&"magic_rabbit", true))
		fresh(cards)
		hold_hero = true
		post(HOME + Vector2(100.0, 0.0))
		var rim := post(HOME + Vector2(-(Magic.PAPER_R + 36.0), 0.0))
		trick(Magic.T_PAPER)
		await cast()
		await finish()
		var got := 0
		for h in hits:
			got += 1 if h.e == rim else 0
		check("more", "streamers reach %d px %s" % [int(Magic.PAPER_R + 36.0), word(on)], 1.0 if on else 0.0, float(got))


func _hide() -> void:
	for on: bool in [true, false]:
		fresh(["hide"] if on else [])
		hold_hero = true
		post(HOME + AT)
		var full := struck(20.0)
		await cast()
		await run(0.3)
		check("hide", "a blow while the hat is in his hand %s" % word(on), 1.0, struck(20.0) / full)
		await finish()
		p.stun_t = 0.0
		p.cd_skill.reset()
		await cast()
		await finish()
		await run(0.6)
		check("hide", "the hat is over him: a blow %s" % word(on), 0.0 if on else 1.0, struck_now(20.0) / full)
		yes("hide", "... and it is drawn that large %s" % word(on), (me()._h_s > 2.0) == on or DisplayServer.get_name() == "headless")
		await run(0.9)
		check("hide", "1.5 s after the trick %s" % word(on), 1.0, struck_now(20.0) / full)


func _seven() -> void:
	for on: bool in [true, false]:
		fresh(["seven"] if on else [])
		hold_hero = true
		post(HOME + AT)
		me()._set_dealt(0.0)
		for i in 14:
			await swing(0)
		await run(0.6)
		check("seven", "fourteen cards %s: hits" % word(on), 16.0 if on else 14.0, float(count(&"magic_b1")))


## What a resumed run gets back: the deck where it was, the last trick, the card with four suits.
func _save() -> void:
	fresh(["four"])
	hold_hero = true
	post(HOME + AT)
	await cast()
	await finish()
	for i in 3:
		await swing(2)
	me()._four = 2
	var pack := p.pack_keeps()
	var next := [me()._dealt, me()._last, me()._casts, me().next_face(1)]
	fresh(["four"])
	p.unpack_keeps(pack)
	yes("save", "the same deck, trick and card again", next == [me()._dealt, me()._last, me()._casts, me().next_face(1)] and me()._four == 2)


func _legs() -> void:
	for on: bool in [true, false]:
		fresh(["legacy:magic:face"] if on else [], false, &"chain")
		hold_hero = true
		var e := post(HOME + Vector2(80.0, 0.0))
		var xs: Array[float] = []
		var stuns := 0
		for i in 60:
			w.hit_one(e, probe(i))
			await run(0.05)
		for h in hits:
			if h.tag == &"probe":
				xs.append(float(h.x))
				stuns += 1 if float(h.stun) > 0.0 else 0
		var dia := 0
		for x in xs:
			dia += 1 if x > 1.55 else 0
		var clubs := count(&"magic_club")
		check("legs", "face %s: sixty basics, twelve faces" % word(on), 12.0 if on else 0.0, float(dia + stuns + clubs))
		yes("legs", "face %s: each of the three came (%d %d %d)" % [word(on), dia, stuns, clubs], (dia > 0 and stuns > 0 and clubs > 0) == on)
		if on:
			check("legs", "face: the burst", 0.45, dealt(&"magic_club"))
	fresh(["legacy:magic:face"], false, &"chain")
	hold_hero = true
	var two: Array[Enemy] = [post(HOME + Vector2(70.0, 0.0)), post(HOME + Vector2(90.0, 0.0))]
	for i in 5:
		for e: Enemy in two:
			w.hit_one(e, probe(i))
	await run(0.1)
	var faces := count(&"magic_club")
	for h in hits:
		faces += 1 if h.tag == &"probe" and (float(h.x) > 1.55 or float(h.stun) > 0.0) else 0
	yes("legs", "face: a swing through two bodies counts once", faces >= 1 and faces <= 2)
	for on: bool in [true, false]:
		fresh(["legacy:magic:card"] if on else [], false, &"chain")
		hold_hero = true
		post(HOME + Vector2(80.0, 0.0))
		for i in 6:
			await swing(i % 3)
		await run(0.5)
		check("legs", "card %s: six basics" % word(on), 2.0 if on else 0.0, float(count(&"magic_leg")))
		check("legs", "card %s: each for" % word(on), 0.55 if on else 0.0, dealt(&"magic_leg"))
	fresh(["legacy:magic:card"], false, &"chain")
	hold_hero = true
	post(HOME + Vector2(80.0, 0.0))
	p.stats.add_base(&"aspd", 2.0)
	for i in 12:
		p.stun_t = 0.0
		p.cancel_action()
		p.aim = Vector2.RIGHT
		p.start_action(p.job.basic(p, i % 3))
		while p.acting():
			await run(0.01)
	await run(0.5)
	check("legs", "card at attack speed 3: twelve basics, all four", 4.0, float(count(&"magic_leg")))
	fresh(["legacy:magic:rabbit"], false, &"chain")
	hold_hero = true
	for i in 3:
		post(HOME + Vector2(170.0 + 30.0 * float(i), 0.0)).stun_t = 0.0
	await cast(&"sub")
	await finish()
	await run(0.7)
	check("legs", "rabbit: on all three", 3.0, float(count(&"magic_sub_rabbit")))
	check("legs", "rabbit: x attack", Magic.LEG_SK_MULT, dealt(&"magic_sub_rabbit"))
	check("legs", "rabbit: cooldown (s)", 12.0, p.cd_sub.left() + 1.5, 0.12)


func probe(i: int) -> Hit:
	var h := Hit.make(&"basic", 1.0, &"light").with_tag(&"probe").with_origin(p.position)
	h.swing_id = 5000 + i
	return h


# ---- strips -----------------------------------------------------------------------------------------------------------------

## Own moments for --kit-strips, the bodies at HIS distance:
##   far0, far1, far2      a basic            spade club diamond heart four      one card of that face
##   birds rabbit paper    that trick         fight                              ten that walk up to him
##   lots                  a storm of attack speed
func begin_strip(what: String) -> void:
	for e: Enemy in w.enemies.duplicate():
		e.position = HOME + Vector2(0.0, -4000.0)
		e.targetable = false
	if what == "fight" or what == "lots":
		for i in 10:
			var e := w.spawn_enemy(&"grunt", HOME + Vector2(230.0 + 34.0 * float(i % 3), 0.0).rotated(float(i) * 0.33 - 1.4), {"instant": true, "stage": 5})
			e.targetable = true
		if what == "lots":
			p.stats.add_base(&"aspd", 1.2)
		auto()
		return
	for v: Vector2 in [Vector2(176.0, 6.0), Vector2(232.0, 2.0), Vector2(222.0, -92.0), Vector2(212.0, 98.0), Vector2(-150.0, 60.0)]:
		dummy(HOME + v)
	var i := ["spade", "club", "diamond", "heart"].find(what)
	if i >= 0:
		deal(i, p.job.has_trait(&"twice"))
		p.start_action(p.job.basic(p, 0))
	elif what == "four":
		me()._four = 1
		p.start_action(p.job.basic(p, 0))
	elif what in ["birds", "rabbit", "paper"]:
		trick(["birds", "rabbit", "paper"].find(what))
		Pad.press(&"skill")
	else:
		p.start_action(p.job.basic(p, int(what.trim_prefix("far"))))
