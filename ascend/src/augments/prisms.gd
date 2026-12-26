class_name Prisms
## Prism augments (stage 10): sixteen rule-changing cards, one per run. Each entry of LIST:
##   { "id": StringName, "name": String, "group": "공" | "방", "glyph": String (one Hangul syllable),
##     "build": String (the build it feeds, same words as the stat cards; "" = any),
##     "chip": String (when it triggers, e.g. "평타"),
##     "text": String (card copy: line 1 is the single best line and stands alone, line 2 is optional),
##     "detail": String (the exact rule with its numbers) }
## apply(id, p) registers the prism's hooks on the player with owner id &"prism".
##
## Rules every prism here follows (design/augments.md §0, BRIEF hard rule 7):
##   - Damage spawned from a hook never strikes inside the hook: it goes through world.defer().
##     It is src &"proc", except 칼날 궤도 (&"summon"), 섬광 질주 (&"dash": the name of that hit
##     class only — there is no dash in the game, the prism cuts the path the hero RAN) and the 쌍격 repeat
##     (&"basic" + echo), exactly as their rows in the spec say.
##   - Nothing here listens to &"proc" / &"summon" / echo hits in order to deal damage, so no prism
##     can chain into itself or into another prism. 균열 and 처형 react to ANY damage, but they
##     spawn none (a status and a kill).
##   - Rolls and counters are evaluated once per swing (Hit.swing_id), never per target.
##   - Per-run state lives in the closures made by apply() and in p.vars; the Director clears both
##     (and the hooks) on every run start. The static vars below are constant geometry only.
##
## One band: taken alone at stage 10, every offensive prism is worth roughly a fifth to two fifths more
## damage in the fight it is built for (measured with paired bot runs: about one to two 희귀 stat cards),
## every defensive one roughly a fifth more staying power — none is the answer to everything. The ones
## that ADD damage (검기, 뇌정, 칼날 궤도, 파열, 섬광 질주) fall behind as the hero's own hits grow, unless
## the build feeds them; the ones that MULTIPLY (쌍격, 필살, 균열, 처형, 과부하, 광란) keep their share.
## A prism is the centre of a build because the STAT cards feed it:
##   여파 (proc_dmg)   every proc here (검기, 뇌정, 칼날 궤도, 파열, the shockwaves) and 섬광 질주 hit harder;
##                     each 여파 card also adds a blade to 칼날 궤도 (2 → 5) and a fork to 뇌정 (3 → 6)
##   파동 (area)       wider 검기, shockwaves and 파열; from 범위 ×1.25 / ×1.55 검기 throws 2 / 3 waves
##   신속 (aspd)       검기, 필살, 쌍격 and 충전 come round faster; 칼날 궤도 spins faster
##   예리 (crit)       more 균열 and 파열; 필살 doubles a harder crit
##   비전 / 순환        과부하, 뇌정 and 충전 turn skills into the main weapon
##   질풍              섬광 질주 comes round a little sooner (its run is covered faster)
## Shockwaves and 파열 are explosions (Hit.explosion): a pirate's 화약 ignites on them.
##
## HUD contract (optional; nothing here needs a HUD):
##   p.buffs chips, id &"prism_<id>" (a chip whose dur is HOLD is a state display, not a timer):
##     prism_swordwave  stacks = swings counted toward the next 검기 (0 .. 2)
##     prism_finisher   stacks = hits counted (0 .. 3); 3 = the next basic is the finisher
##     prism_undying    stacks 1 = ready, 0 = spent until the next boss stage is cleared
##     prism_barrier    stacks 1 = shield up; stacks 0 with dur 7 = recharging (timer = time left)
##     prism_laststand  stacks = current damage bonus in percent (0 .. 50)
##     prism_retaliate  dur 1.5 = internal cooldown running
##     prism_frenzy     stacks = 광란 stacks (1 .. 5), dur = time left
##   p.vars[&"prism_pulse"][id] = G.rt of that prism's last trigger (pulse the chip when it changes)
##   p.vars[&"prism_count"][id] = how many times it triggered this run (tests / result screen)

const HOLD := 99999.0
const SFX_GAP := 0.08               # real seconds between two throttled proc sounds

# 쌍격
const TWIN_BAG := 5                 # shuffle bag: TWIN_WINS winning draws in every TWIN_BAG swings that hit
const TWIN_WINS := 3
const TWIN_DELAY := 0.12
const TWIN_KNOCK := 4.0             # the repeat pins the target instead of pushing it out of reach
const TWIN_REACH := 150.0           # a repeat whose target already died jumps to an enemy this close
# 과부하
const OVERLOAD_CD := -0.30
const OVERLOAD_DMG := 0.30
# 검기
const WAVE_EVERY := 3
const WAVE_MULT := 1.3
const WAVE_SIDE_MULT := 0.5         # the extra waves a wide 범위 adds
const WAVE_FAN := 0.26              # radians between the waves of a fan
const WAVE_AREA_2 := 1.25           # 범위 at which a second / third wave appears
const WAVE_AREA_3 := 1.55
const WAVE_RANGE := 520.0
const WAVE_SPEED := 900.0
const WAVE_RADIUS := 30.0           # × area
# 뇌정
const BOLT_MULT := 2.6
const BOLT_STUN := 0.5              # Enemy.stun() gives bosses 30 % of it
const BOLT_PER_CAST := 3
const BOLT_GAP := 0.07
const FORK_COUNT := 3
const FORK_MAX := 6                 # + one fork per 여파 card
const FORK_RANGE := 180.0
const FORK_MULT := 0.6
# 필살
const FIN_HITS := 3
const FIN_MULT := 2.5
const FIN_STOP := 0.09
# 균열
const RIFT_CRIT := 0.15
const RIFT_VULN := 0.30
const RIFT_TIME := 3.0
# 섬광 질주
const FLASH_MULT := 2.2
const FLASH_RADIUS := 34.0          # × area
const FLASH_DELAY := 0.15
const FLASH_REFUND := 0.30
const FLASH_RUN := 170.0            # px of unbroken running that make one cut (what a dash used to cover)
const FLASH_CD := 2.5               # seconds between two cuts (what the dash's cooldown used to be)
const FLASH_STOP := 0.05
# 처형
const EXEC_AT := 0.20
const EXEC_BIG_AT := 0.40
const EXEC_BIG_VULN := 0.50
# 칼날 궤도
const ORBIT_BLADES := 2
const ORBIT_MAX := 5                # + one blade per 여파 card
const ORBIT_R := 80.0               # × area
const ORBIT_PERIOD := 1.0           # ÷ sqrt(aspd), at most 1.5× faster
const ORBIT_TOUCH := 26.0
const ORBIT_MULT := 0.4
const ORBIT_ICD := 0.5
# 배수진
const STAND_PER_PCT := 0.8
const STAND_MAX := 50.0
const STAND_BEAT_BELOW := 0.4
# 파열
const BURST_CRIT := 0.15
const BURST_SHARE := 0.6
const BURST_R := 70.0               # × area
const BURST_PER_FRAME := 3
# 광란
const FRENZY_PER := 0.10
const FRENZY_MAX := 5
const FRENZY_TIME := 4.0
# 충전
const CHARGE_REFUND := 1.0
# 결정 방벽
const BARRIER_WAIT := 7.0
const BARRIER_FRAC := 0.08
const BARRIER_R := 150.0            # × area
const BARRIER_MULT := 2.0
const BARRIER_STUN := 0.5
const BARRIER_ARMOR := 0.3
const BARRIER_KNOCK := 60.0
# 불사
const UNDYING_HP := 0.30
const UNDYING_INVULN := 2.0
const UNDYING_R := 160.0            # × area
const UNDYING_MULT := 3.0
const UNDYING_KNOCK := 200.0
const UNDYING_SLOW := 0.4
# 응징
const RETAL_TAKEN := -0.20
const RETAL_R := 130.0              # × area
const RETAL_MULT := 3.0
const RETAL_STUN := 0.6
const RETAL_ICD := 1.5
const RETAL_KNOCK := 40.0

const LIST: Array[Dictionary] = [
	{"id": &"twin", "name": "두 번 치기", "group": "공", "glyph": "쌍", "build": "평타", "chip": "평타",
		"text": "평타 5번 중 3번은 두 번 친다",
		"detail": "맞힌 평타 5번 중 3번, 맞은 적 모두가 0.12초 뒤 같은 피해를 한 번 더 받는다. 치명타 여부도 같다. 그 적이 이미 쓰러졌으면 가까운 적이 대신 맞는다."},
	{"id": &"overload", "name": "과부하", "group": "공", "glyph": "과", "build": "스킬", "chip": "상시",
		"text": "스킬 쿨타임 -30%\n스킬 피해 +30%",
		"detail": "스킬과 유산 스킬의 쿨타임 -30%, 피해 +30%. 이 효과로는 쿨타임이 기본의 40%(최소 1.5초) 밑으로 줄지 않는다."},
	{"id": &"swordwave", "name": "검기", "group": "공", "glyph": "검", "build": "평타", "chip": "평타 3번째",
		"text": "평타 3번째마다 관통 검기\n범위가 넓으면 검기가 늘어난다",
		"detail": "평타를 3번 휘두를 때마다(빗나가도) 공격력 130%의 검기가 520 거리까지 모든 적을 꿰뚫는다. 범위 1.25배부터 2갈래, 1.55배부터 3갈래(곁가지는 50%)."},
	{"id": &"thunder", "name": "벼락", "group": "공", "glyph": "뇌", "build": "스킬", "chip": "스킬 적중",
		"text": "스킬에 맞은 적에게 벼락\n주변 적 3명에게 튄다",
		"detail": "벼락은 공격력 260%에 0.5초 기절(보스 0.15초). 180 거리 안의 적 3명에게 60%로 튄다. 스킬 한 번에 벼락 3번, 적마다 1번. 특성 강화 카드 1장마다 튀는 수 +1(최대 6)."},
	{"id": &"finisher", "name": "결정타", "group": "공", "glyph": "필", "build": "치명", "chip": "평타 4번째",
		"text": "평타 4번째는 2.5배 치명타",
		"detail": "평타를 3번 맞히면 다음 평타가 맞을 때까지 장전된다. 그 평타에 맞은 적은 모두 치명타로 2.5배 피해를 받는다."},
	{"id": &"rift", "name": "약점 노출", "group": "공", "glyph": "균", "build": "치명", "chip": "치명타",
		"text": "치명타 맞은 적은 받는 피해 +30%\n치명타 확률 +15%",
		"detail": "치명타 확률 +15%. 어떤 공격이든 치명타에 맞은 적은 3초간 받는 피해 +30%. 다시 맞으면 3초로 갱신."},
	{"id": &"flash", "name": "섬광 질주", "group": "공", "glyph": "섬", "build": "기동", "chip": "달리기",
		"text": "달려 지나온 길을 벤다\n맞히면 다음 섬광이 30% 빨리 온다",
		"detail": "멈추지 않고 170 거리를 달리면 0.15초 뒤 지나온 길의 적을 공격력 220%로 벤다. 2.5초에 한 번. 하나라도 맞으면 다음 섬광이 30% 빨리 준비된다. 특성 강화 카드가 이 피해도 올린다."},
	{"id": &"execute", "name": "처형", "group": "공", "glyph": "처", "build": "", "chip": "체력 20% 이하",
		"text": "체력 20% 이하의 적은 즉사\n보스는 40% 이하에서 받는 피해 +50%",
		"detail": "피해를 입고 체력이 20% 이하로 남은 적은 즉사한다. 보스와 정예는 즉사하지 않고, 체력 40% 이하에서 받는 피해 +50%."},
	{"id": &"orbit", "name": "회전 칼날", "group": "공", "glyph": "칼", "build": "특성", "chip": "상시",
		"text": "칼날 2개가 주위를 돌며 벤다\n특성 강화 카드마다 칼날 +1",
		"detail": "칼날이 80 거리에서 1초에 한 바퀴 돈다. 닿은 적은 공격력 40% 피해, 적마다 0.5초에 한 번. 특성 강화 카드 1장마다 칼날 +1(최대 5), 공격 속도가 빠르면 더 빨리 돈다."},
	{"id": &"laststand", "name": "배수진", "group": "공", "glyph": "배", "build": "", "chip": "체력 감소",
		"text": "잃은 체력만큼 강해진다\n최대 +50%",
		"detail": "잃은 체력 1%마다 주는 모든 피해 +0.8%. 체력 37% 이하에서 최대 +50%."},
	{"id": &"burst", "name": "치명 폭발", "group": "공", "glyph": "파", "build": "치명", "chip": "치명타",
		"text": "치명타가 주변으로 터진다\n치명타 확률 +15%",
		"detail": "치명타 확률 +15%. 평타·스킬·섬광 질주의 치명타가 맞은 적 주변 70 범위에 그 피해의 60%를 퍼뜨린다. 한 번에 3곳까지. 폭발로 취급한다."},
	{"id": &"frenzy", "name": "광란", "group": "공", "glyph": "광", "build": "평타", "chip": "처치",
		"text": "처치할 때마다 공격 속도 +10%\n5번까지 쌓이고 4초 유지",
		"detail": "적을 처치할 때마다 공격 속도 +10%(최대 5번, +50%). 4초 안에 다시 처치하면 이어진다. 보스는 체력 8%마다 처치 1번으로 친다."},
	{"id": &"charge", "name": "충전", "group": "공", "glyph": "충", "build": "스킬", "chip": "평타 적중",
		"text": "평타가 맞으면 스킬 쿨타임 -1초",
		"detail": "평타 한 번이 맞을 때마다 스킬과 유산 스킬의 쿨타임이 1초 줄어든다. 쿨타임이 기본의 40%(최소 1.5초) 밑으로는 줄지 않는다."},
	{"id": &"barrier", "name": "보호막", "group": "방", "glyph": "결", "build": "생존", "chip": "7초 무피격",
		"text": "7초간 안 맞으면 보호막\n깨질 때 터진다",
		"detail": "라운드 시작과 7초 무피격 때 최대 체력 18% 보호막. 깨지면 150 범위에 공격력 200% 피해와 0.5초 기절(보스 제외)."},
	{"id": &"undying", "name": "불사", "group": "방", "glyph": "불", "build": "생존", "chip": "치명상",
		"text": "죽음을 한 번 버틴다\n보스를 넘으면 다시 준비된다",
		"detail": "죽을 피해를 막고 체력 30%로 버틴다. 2초 무적, 160 범위에 공격력 300% 충격파가 적을 밀어낸다. 보스 스테이지를 넘길 때마다 다시 준비된다."},
	{"id": &"retaliate", "name": "반격", "group": "방", "glyph": "응", "build": "생존", "chip": "피격",
		"text": "받는 피해 -20%\n맞으면 충격파로 되갚는다",
		"detail": "받는 피해 -20%. 맞으면 130 범위에 공격력 300% 피해와 0.6초 기절(보스 제외). 1.5초에 한 번."},
]

## 결정 방벽: the six corners of the crystal shell, around the chest.
static var HEX: PackedVector2Array = PackedVector2Array([
	Vector2(0, -64), Vector2(42, -34), Vector2(42, 30), Vector2(0, 60), Vector2(-42, 30), Vector2(-42, -34),
])
## 균열: the crack that flashes on a body, in unit space (scaled by the body radius).
static var CRACK: PackedVector2Array = PackedVector2Array([
	Vector2(-0.85, -1.15), Vector2(-0.2, -0.4), Vector2(-0.5, 0.05), Vector2(0.2, 0.45), Vector2(0.0, 0.85), Vector2(0.7, 1.3),
])


static func apply(id: StringName, p: Player) -> void:
	var key := StringName("prism_on_" + String(id))
	if p.vars.has(key):
		return                      # a prism is unique: never register its hooks twice
	p.vars[key] = true
	if not p.vars.has(&"prism_pulse"):
		p.vars[&"prism_pulse"] = {}
		p.vars[&"prism_count"] = {}
	match id:
		&"twin":
			_twin(p)
		&"overload":
			_overload(p)
		&"swordwave":
			_swordwave(p)
		&"thunder":
			_thunder(p)
		&"finisher":
			_finisher(p)
		&"rift":
			_rift(p)
		&"flash":
			_flash(p)
		&"execute":
			_execute(p)
		&"orbit":
			_orbit(p)
		&"laststand":
			_laststand(p)
		&"burst":
			_burst(p)
		&"frenzy":
			_frenzy(p)
		&"charge":
			_charge(p)
		&"barrier":
			_barrier(p)
		&"undying":
			_undying(p)
		&"retaliate":
			_retaliate(p)
		_:
			p.vars.erase(key)
			push_warning("Prisms: unknown prism '%s'" % id)


static func glyph_of(id: StringName) -> String:
	for d in LIST:
		if d.id == id:
			return String(d.glyph)
	return "프"


# --- shared helpers ------------------------------------------------------------------------------------

## Mark a trigger: the HUD chip pulses whenever the timestamp changes; the count is for tests.
static func _pulse(p: Player, id: StringName) -> void:
	var at: Dictionary = p.vars.get(&"prism_pulse", {})
	at[id] = G.rt
	var n: Dictionary = p.vars.get(&"prism_count", {})
	n[id] = int(n.get(id, 0)) + 1


## Proc sounds share one 80 ms throttle; `force` is for the rare big ones (shatter, revive, first bolt).
static func _sfx(p: Player, id: StringName, volume: float = 0.8, pitch: float = 1.0, force: bool = false) -> void:
	var last: float = p.vars.get(&"prism_sfx_at", -1.0)
	if not force and G.rt - last < SFX_GAP:
		return
	p.vars[&"prism_sfx_at"] = G.rt
	Sfx.play(id, volume, pitch)


## Shockwave around the player on the NEXT tick, as proc damage. `stun` never applies to bosses.
static func _nova(p: Player, radius: float, mult: float, stun: float, knock: float, tag: StringName) -> void:
	var burst := func() -> void:
		if p.dead:
			return
		var w := p.world
		var c := p.position
		var r := radius * p.area()
		_fx_nova(c, r)
		var near := w.enemies_in_circle(c, r)
		if near.is_empty():
			return
		var h := Hit.make(&"proc", mult, &"proc").with_knock(knock).with_tag(tag).as_explosion()
		h.origin = c
		if stun <= 0.0:
			w.strike_list(near, h)
			return
		var soft: Array[Enemy] = []
		var hard: Array[Enemy] = []
		for e in near:
			if e.is_boss:
				hard.append(e)
			else:
				soft.append(e)
		if not hard.is_empty():
			w.strike_list(hard, h)
		if not soft.is_empty():
			var hs := h.clone()
			hs.stun = stun
			w.strike_list(soft, hs)
	p.world.defer(0.0, burst)


## An enemy captured by a deferred call: null when it has been freed, died or left play meanwhile.
static func _alive(enemy_id: int) -> Enemy:
	var e := instance_from_id(enemy_id) as Enemy
	if e == null or e.dead or not e.targetable:
		return null
	return e


# --- 쌍격: 3 of every 5 basic swings that hit land a second time ------------------------------------------

class TwinState:
	var left: int = 0            # draws left in the shuffle bag
	var wins: int = 0            # winning draws left in it
	var win_swing: int = -1
	var batch: Array = []        # the winning swing's hits that land on the same tick (Array of Hit)
	var batch_swing: int = -1
	var batch_at: float = -1.0


static func _twin(p: Player) -> void:
	var st := TwinState.new()
	var on_connect := func(h: Hit, _e: Enemy) -> void:
		# one draw per swing, on its first hit
		if st.left <= 0:
			st.left = TWIN_BAG
			st.wins = TWIN_WINS
		var win := int(G.rng.randi() % st.left) < st.wins
		st.left -= 1
		if win:
			st.wins -= 1
			st.win_swing = h.swing_id
	var on_basic := func(h: Hit, e: Enemy) -> void:
		if h.echo or h.swing_id != st.win_swing or e.dead:
			return
		if st.batch_swing != h.swing_id or st.batch_at != G.t:
			var list: Array = []
			st.batch = list
			st.batch_swing = h.swing_id
			st.batch_at = G.t
			p.world.defer(TWIN_DELAY, func() -> void: _twin_echo(p, list))
		st.batch.append(h)
	p.on(&"basic_connect", on_connect, &"prism")
	p.on(&"basic_hit", on_basic, &"prism")


static func _twin_same(a: Hit, b: Hit) -> bool:
	return (a.crit == b.crit and a.mult == b.mult and a.flat == b.flat and a.crit_dmg_add == b.crit_dmg_add
			and a.feel == b.feel and a.stun == b.stun and a.dir == b.dir and a.origin == b.origin and a.tag == b.tag)


## Every target of the winning swing takes the same hit again, as a basic ECHO with the same crit
## result. The repeat carries the first hit's base damage as a flat amount (mult 0), so "pre_hit"
## hooks that scale h.mult cannot apply twice; it fires basic_hit (낙인, 화약) and is never repeated.
static func _twin_echo(p: Player, list: Array) -> void:
	if p.dead:
		return
	var n := list.size()
	var used := PackedByteArray()
	used.resize(n)
	var shown := 0
	for i in n:
		if used[i] == 1:
			continue
		var src: Hit = list[i]
		var targets: Array[Enemy] = []
		for k in range(i, n):
			if used[k] == 1:
				continue
			var other: Hit = list[k]
			if k != i and not _twin_same(src, other):
				continue
			used[k] = 1
			var e: Enemy = null
			var at := p.position
			if is_instance_valid(other.target):
				e = other.target as Enemy
				at = (other.target as Node2D).position
			if e == null or e.dead or not e.targetable or e in targets:
				e = _twin_next(p, at, targets)     # its target is gone: the repeat is not wasted
			if e == null:
				continue
			targets.append(e)
			var d := other.dir if other.dir != Vector2.ZERO else (e.position - other.origin).normalized()
			_fx_twin(e, d, shown)
			shown += 1
		if targets.is_empty():
			continue
		var t := src.clone()
		t.flat = p.atk() * src.mult + src.flat
		t.mult = 0.0
		t.echo = true
		t.can_crit = false
		t.force_crit = src.crit
		t.knock = TWIN_KNOCK
		t.launch = 0.0
		p.world.strike_list(targets, t)
	if shown > 0:
		_sfx(p, &"level_tick", 0.8, 1.6)
		_pulse(p, &"twin")


## The nearest live enemy within TWIN_REACH of `at` that this repeat does not already hit.
static func _twin_next(p: Player, at: Vector2, taken: Array[Enemy]) -> Enemy:
	var best: Enemy = null
	var bd := TWIN_REACH * TWIN_REACH
	for o: Enemy in p.world.enemies:
		if o.dead or not o.targetable or o in taken:
			continue
		var dd := o.position.distance_squared_to(at)
		if dd < bd:
			bd = dd
			best = o
	return best


# --- 과부하: skills come back 30 % sooner and hit 30 % harder ------------------------------------------------

class ReadyState:
	var skill_ready: bool = true
	var sub_ready: bool = true


static func _overload(p: Player) -> void:
	p.stats.add(&"prism_overload", &"cd_mul", OVERLOAD_CD, "card")
	p.stats.add(&"prism_overload", &"skill_dmg", OVERLOAD_DMG, "card")
	var st := ReadyState.new()
	var on_skill := func(kind: StringName) -> void:
		_overload_floor(p, p.cd_skill if kind == &"skill" else p.cd_sub)
		_fx_overload_cast(p)
		_pulse(p, &"overload")
	var on_update := func(_dt: float) -> void:
		_watch_ready(p, st)
	p.on(&"skill", on_skill, &"prism")
	p.on(&"update", on_update, &"prism")


## The moment a skill comes back: a tick and a ring (과부하, 충전).
static func _watch_ready(p: Player, st: ReadyState) -> void:
	var a := p.cd_skill.ready()
	var b := p.cd_sub.ready()
	var has_skill := p.job != null and p.job.skill_label != ""
	if (a and not st.skill_ready and has_skill) or (b and not st.sub_ready and not p.sub_skill.is_empty()):
		_sfx(p, &"ui_ready", 0.5, 1.2)
		_fx_overload_ready(p)
	st.skill_ready = a
	st.sub_ready = b


## "The floor applies": the cut never takes a cooldown under max(40 % of its base, 1.5 s) — and never
## makes it longer than it would be without this prism. Only touches a cooldown that was just started.
static func _overload_floor(p: Player, cd: Cooldown) -> void:
	var cut := p.stats.get_stat(&"cd_mul") / (1.0 + p.stats.get_stat(&"haste"))
	if cut <= 0.0 or absf(cd.ready_at - (G.t + cd.total)) > 0.001:
		return
	var base := cd.total / cut
	var want := minf(maxf(base * 0.4, 1.5), cd.total / (1.0 + OVERLOAD_CD))
	if cd.total < want:
		cd.total = want
		cd.ready_at = G.t + want
		cd.min_ready_at = G.t + want


# --- 검기: every 3rd basic swing also throws a piercing wave -------------------------------------------------

class SwingCount:
	var n: int = 0


static func _swordwave(p: Player) -> void:
	var st := SwingCount.new()
	var g := glyph_of(&"swordwave")
	p.set_buff(&"prism_swordwave", g, HOLD, 0)
	var on_swing := func(_swing_id: int, _tag: StringName) -> void:
		st.n += 1
		if st.n < WAVE_EVERY:
			p.set_buff(&"prism_swordwave", g, HOLD, st.n)
			return
		st.n = 0
		p.set_buff(&"prism_swordwave", g, HOLD, 0)
		# at the auto-target, or straight along the aim
		var dir := p.aim
		if is_instance_valid(p.aim_target) and not p.aim_target.dead:
			var v := p.aim_target.position - p.position
			if v.length() > 4.0:
				dir = v.normalized()
		p.world.defer(0.0, func() -> void: _wave_fan(p, dir))
	p.on(&"basic_swing", on_swing, &"prism")


## One wave, or a fan of two / three once 범위 is wide enough (the extra ones are weaker).
static func _wave_fan(p: Player, dir: Vector2) -> void:
	if p.dead:
		return
	var area := p.area()
	var n := 1 + (1 if area >= WAVE_AREA_2 else 0) + (1 if area >= WAVE_AREA_3 else 0)
	match n:
		1:
			_wave_fire(p, dir, WAVE_MULT)
		2:
			_wave_fire(p, dir.rotated(-WAVE_FAN * 0.5), WAVE_MULT)
			_wave_fire(p, dir.rotated(WAVE_FAN * 0.5), WAVE_SIDE_MULT)
		_:
			_wave_fire(p, dir, WAVE_MULT)
			_wave_fire(p, dir.rotated(-WAVE_FAN), WAVE_SIDE_MULT)
			_wave_fire(p, dir.rotated(WAVE_FAN), WAVE_SIDE_MULT)
	Sfx.play(&"slash", 0.7, 1.2)
	_pulse(p, &"swordwave")


static func _wave_fire(p: Player, dir: Vector2, mult: float) -> void:
	var h := Hit.make(&"proc", mult, &"proc").with_knock(12.0).with_tag(&"prism_swordwave")
	h.melee = false
	var on_cut := func(target: Actor, _at: Vector2) -> void:
		_sfx(p, &"hit_blade", 0.6, 1.25)
		_fx_wave_hit(target, dir)
	var pr := p.world.shoot({
		"team": 0, "pos": p.position + dir * 24.0, "vel": dir * WAVE_SPEED, "radius": WAVE_RADIUS * p.area(), "hit": h,
		"range": WAVE_RANGE, "pierce": -1, "height": 44.0, "on_hit": on_cut,
	})
	_fx_wave_launch(p, pr, dir)


# --- 뇌정: skill hits call lightning down --------------------------------------------------------------------

class BoltState:
	var cast: int = -1
	var n: int = 0
	var seen: Dictionary = {}    # enemy instance id -> true, for the current cast


static func _thunder(p: Player) -> void:
	var st := BoltState.new()
	var on_hit := func(h: Hit, e: Enemy) -> void:
		# a target the skill itself killed still calls its bolt: it lands where the body fell and forks
		if h.echo or (h.src != &"skill" and h.src != &"sub"):
			return
		var cast := h.cast_id if h.cast_id != 0 else p.cast_id
		if cast != st.cast:
			st.cast = cast
			st.n = 0
			st.seen.clear()
		var key := e.get_instance_id()
		if st.n >= BOLT_PER_CAST or st.seen.has(key):
			return
		st.seen[key] = true
		st.n += 1
		var first := st.n == 1
		var at := e.position
		p.world.defer(BOLT_GAP * (st.n - 1), func() -> void: _bolt(p, key, at, first))
	p.on(&"hit", on_hit, &"prism")


## One bolt: ATK×3 and a 0.5 s stun on the struck enemy, then it forks to the 3 nearest enemies within
## 180 px for ATK×1 each (one more fork per 여파 card, at most 6). If the target died meanwhile the bolt
## still lands where it stood and forks.
static func _bolt(p: Player, enemy_id: int, at: Vector2, first: bool) -> void:
	if p.dead:
		return
	var w := p.world
	var main := _alive(enemy_id)
	if main != null:
		at = main.position
	_sfx(p, &"thunder", 0.9 if first else 0.6, 1.0 if first else 1.2, first)
	if first:
		G.haptic(2)
	_fx_bolt(at, first)
	_pulse(p, &"thunder")
	if main != null:
		var h := Hit.make(&"proc", BOLT_MULT, &"proc").with_knock(0.0).with_stun(BOLT_STUN).with_tag(&"prism_thunder")
		h.melee = false
		h.origin = at
		w.hit_one(main, h)
	var near := w.enemies_in_circle(at, FORK_RANGE)
	for k in mini(FORK_MAX, FORK_COUNT + Growth.card_count(p, &"proc_dmg")):
		var best: Enemy = null
		var bd := INF
		for o in near:
			if o == main or o.dead or not o.targetable:
				continue
			var dd := o.position.distance_squared_to(at)
			if dd < bd:
				bd = dd
				best = o
		if best == null:
			break
		near.erase(best)
		_fx_fork(at, best, k)
		var hc := Hit.make(&"proc", FORK_MULT, &"proc").with_knock(0.0).with_tag(&"prism_thunder_fork")
		hc.melee = false
		hc.origin = at
		w.hit_one(best, hc)


# --- 필살: three basics that hit arm the fourth -------------------------------------------------------------

class FinState:
	var hits: int = 0
	var armed: bool = false
	var arm_swing: int = -1      # the swing whose hit armed it (its other targets are not the finisher)
	var fin_swing: int = -1      # the swing being delivered as the finisher


static func _finisher(p: Player) -> void:
	var st := FinState.new()
	var g := glyph_of(&"finisher")
	p.set_buff(&"prism_finisher", g, HOLD, 0)
	var on_pre := func(h: Hit, e: Enemy) -> void:
		if h.src != &"basic" or h.swing_id <= 0:
			return
		if h.echo:
			# a repeat of a finisher hit (쌍격, 잔영) crits too; the doubling is in what it repeats, never added twice
			if h.swing_id == st.fin_swing:
				h.force_crit = true
			return
		if st.armed and h.swing_id != st.arm_swing:
			# the armed swing connects: every hit of this swing id is the finisher
			st.armed = false
			st.hits = 0
			st.fin_swing = h.swing_id
			p.set_buff(&"prism_finisher", g, HOLD, 0)
			p.world.add_hitstop(FIN_STOP)
			G.haptic(3)
			_fx_finisher_hit(p, e, h)
			_pulse(p, &"finisher")
		if h.swing_id == st.fin_swing:
			h.force_crit = true
			h.mult *= FIN_MULT
			h.flat *= FIN_MULT
	var on_connect := func(h: Hit, _e: Enemy) -> void:
		# counts swings that hit; the finisher itself is not counted
		if st.armed or h.swing_id == st.fin_swing:
			return
		st.hits += 1
		if st.hits >= FIN_HITS:
			st.hits = FIN_HITS
			st.armed = true
			st.arm_swing = h.swing_id
			_sfx(p, &"ui_ready", 0.5, 1.4)
			_fx_finisher_armed(p)
		p.set_buff(&"prism_finisher", g, HOLD, st.hits)
	var on_draw := func(ci: CanvasItem, j: Rig.Joints) -> void:
		if st.armed:
			_draw_finisher_glint(ci, j)
	p.on(&"pre_hit", on_pre, &"prism")
	p.on(&"basic_connect", on_connect, &"prism")
	p.on(&"draw_front", on_draw, &"prism")


# --- 균열: crits open a wound that takes more damage ----------------------------------------------------------

## One overlay node draws the crack on every enemy that carries 균열 (never a node per enemy).
class RiftMarks extends Node2D:
	var dead: bool = false
	var marks: Dictionary = {}       # enemy instance id -> world time its crack opened

	func tick(_dt: float) -> void:
		for key: int in marks.keys():
			var e := instance_from_id(key) as Enemy
			if e == null or e.dead or e.stack_n(&"prism_rift") <= 0:
				marks.erase(key)
		queue_redraw()

	func _draw() -> void:
		Prisms._draw_rifts(self)


static func _rift(p: Player) -> void:
	p.stats.add(&"prism_rift", &"crit", RIFT_CRIT, "card")
	_look_stack_styles()
	var holder: Array = [null]
	var on_crit := func(_h: Hit, e: Enemy) -> void:
		if e.dead:
			return
		var fresh := e.stack_n(&"prism_rift") == 0
		e.add_vuln(&"prism_rift", RIFT_VULN, RIFT_TIME)
		e.add_stack(&"prism_rift", 1, 1, RIFT_TIME)       # the status itself; refreshed by every crit
		if not fresh:
			return
		# the world frees its extras between stages: make the overlay again when it is gone
		var cur: Variant = holder[0]
		if not is_instance_valid(cur) or (cur as RiftMarks).dead:
			var made := RiftMarks.new()
			made.z_index = 1
			p.world.add_extra(made)
			holder[0] = made
		(holder[0] as RiftMarks).marks[e.get_instance_id()] = G.t
		_sfx(p, &"mark_pop", 0.45, 1.9)
		_fx_rift(e)
		_pulse(p, &"rift")
	p.on(&"crit", on_crit, &"prism")


# --- 섬광 질주: the path the hero RAN is cut ---------------------------------------------------------------------
# There is no dash in the game. The prism keeps its rule with the thing the player does instead: an
# unbroken run of FLASH_RUN px (what a dash used to cover) cuts everything on the stretch just run,
# FLASH_DELAY later, at most once every FLASH_CD seconds (what the dash's cooldown used to be); a cut
# that hits brings the next one FLASH_REFUND sooner.

static func _flash(p: Player) -> void:
	var st := {"from": p.position, "ready_at": 0.0}
	var on_update := func(_dt: float) -> void:
		if p.dead:
			return
		var top := p.stats.get_stat(&"move")
		var from: Vector2 = st.from
		var run := p.position - from
		var ready_at: float = st.ready_at
		if G.t < ready_at or p.vel.length_squared() < top * top * 0.25 or p.vel.dot(run) < 0.0:
			st.from = p.position                      # not back yet, standing, or turned round: the run starts over here
			return
		var d := run.length()
		if d < FLASH_RUN:
			return
		var to := p.position
		var dir := run / d
		st.from = to
		st.ready_at = G.t + FLASH_CD
		_fx_flash_ghost(p, 0)
		_fx_flash_hang(from, to)                      # the cut hangs in the air first ...
		var land := func() -> void:                   # ... and lands 0.15 s later
			if p.dead:
				return
			# a prism's damage: 여파 raises it although it is a direct hit (hit class &"dash")
			var h := Hit.make(&"dash", FLASH_MULT * p.stats.get_stat(&"proc_dmg"), &"blade").with_dir(dir).with_tag(&"prism_flash")
			var n := p.world.strike_capsule(from, to, FLASH_RADIUS * p.area(), h)
			Sfx.play(&"slash", 0.8, 1.2)
			_fx_flash_cut(from, to, n > 0)
			if n <= 0:
				return
			st.ready_at = float(st.ready_at) - FLASH_CD * FLASH_REFUND
			p.world.add_hitstop(FLASH_STOP)
			_fx_flash_refund(p)
			_pulse(p, &"flash")
		p.world.defer(FLASH_DELAY, land)
	p.on(&"update", on_update, &"prism")


# --- 처형: the last fifth of an enemy's health does not exist ---------------------------------------------------

static func _execute(p: Player) -> void:
	_look_stack_styles()
	var on_pre := func(_h: Hit, e: Enemy) -> void:
		# bosses and elites at 35 % HP or less take +50 % (the shared "받는 피해 증가" bucket, cap +50 %)
		if not (e.is_boss or e.is_elite) or e.hp > e.max_hp * EXEC_BIG_AT:
			return
		e.add_vuln(&"prism_execute", EXEC_BIG_VULN, 2.0)
		if e.stack_n(&"prism_execute") == 0:
			_sfx(p, &"sheathe", 0.7, 0.9)
			_fx_execute_mark(e)
			_pulse(p, &"execute")
		e.add_stack(&"prism_execute", 1, 1, 4.0)
	var on_hit := func(h: Hit, e: Enemy) -> void:
		if e.dead or e.is_boss or e.is_elite or e.hp > e.max_hp * EXEC_AT:
			return
		# the kill is credited to this hit: the world counts it and fires the kill hooks right after
		e.die(h)
		h.killed = true
		_sfx(p, &"sheathe", 0.8, 1.1)
		_fx_execute(e)
		_pulse(p, &"execute")
	p.on(&"pre_hit", on_pre, &"prism")
	p.on(&"hit", on_hit, &"prism")


# --- 칼날 궤도: blades circle the hero ------------------------------------------------------------------------

class OrbitSpin:
	var ang: float = 0.0             # the shared angle of the ring of blades
	var mods_n: int = -1
	var want: int = 2


## One orbiting blade. Its node sits on the blade's GROUND point, so the y-sort puts it behind or in
## front of the hero and the enemies correctly. Ticked by the world as an extra (after the enemies).
class OrbitBlade extends Node2D:
	var dead: bool = false
	var p: Player
	var spin: OrbitSpin
	var phase: float = 0.0
	var index: int = 0
	var cds: Dictionary              # enemy instance id -> world time of its next allowed hit (shared by all)
	var ang: float = 0.0
	var orbit_r: float = 80.0

	func tick(_dt: float) -> void:
		if not is_instance_valid(p):
			dead = true
			return
		orbit_r = Prisms.ORBIT_R * p.area()
		ang = spin.ang + phase
		position = p.position + Vector2(cos(ang), sin(ang)) * orbit_r
		visible = not (p.dead or p.cloaked)
		if not p.dead:
			Prisms._orbit_touch(self)
		queue_redraw()

	func _draw() -> void:
		Prisms._draw_blade(self)

	func draw_glow(ci: CanvasItem) -> void:
		Prisms._glow_blade(ci, self)


## Two blades, one more for every 여파 card (at most ORBIT_MAX); they spin faster with 공격 속도.
static func _orbit(p: Player) -> void:
	var blades: Array = []
	var cds: Dictionary = {}
	var spin := OrbitSpin.new()
	var on_update := func(dt: float) -> void:
		var fast := clampf(sqrt(p.stats.get_stat(&"aspd")), 1.0, 1.5)
		spin.ang = fmod(spin.ang + dt * TAU / ORBIT_PERIOD * fast, TAU)
		if spin.mods_n != p.stats.mods.size():
			spin.mods_n = p.stats.mods.size()
			spin.want = clampi(ORBIT_BLADES + Growth.card_count(p, &"proc_dmg"), ORBIT_BLADES, ORBIT_MAX)
		var want := spin.want
		while blades.size() > want:
			var gone: Variant = blades.pop_back()
			if is_instance_valid(gone):
				(gone as OrbitBlade).dead = true
		while blades.size() < want:
			blades.append(null)
		# the world frees extras on clear_all(): bring the blades back whenever they are gone
		for i in want:
			var cur: Variant = blades[i]
			if is_instance_valid(cur) and not (cur as OrbitBlade).dead:
				(cur as OrbitBlade).phase = TAU * float(i) / float(want)
				continue
			var b := OrbitBlade.new()
			b.p = p
			b.spin = spin
			b.cds = cds
			b.phase = TAU * float(i) / float(want)
			b.index = i
			b.z_index = 0
			p.world.add_extra(b)
			b.tick(0.0)
			blades[i] = b
	p.on(&"update", on_update, &"prism")


## Everything inside the blade's touch radius is cut, each enemy at most once per ORBIT_ICD.
static func _orbit_touch(b: OrbitBlade) -> void:
	var p := b.p
	var list := p.world.enemies
	var i := 0
	while i < list.size():
		var e := list[i]
		i += 1
		if e.dead or not e.targetable:
			continue
		var reach := ORBIT_TOUCH + e.radius
		if e.position.distance_squared_to(b.position) > reach * reach:
			continue
		var key := e.get_instance_id()
		if G.t < float(b.cds.get(key, 0.0)):
			continue
		b.cds[key] = G.t + ORBIT_ICD
		var dir := Vector2(-sin(b.ang), cos(b.ang))        # the way the blade travels
		var h := Hit.make(&"summon", ORBIT_MULT, &"proc").with_knock(0.0).with_dir(dir).with_tag(&"prism_orbit")
		h.melee = false
		h.no_flinch = true            # the blades are damage, not a stun lock
		p.world.hit_one(e, h)
		_sfx(p, &"hit_blade", 0.3, 1.7)
		_fx_orbit_hit(e, dir, b.index)
		_pulse(p, &"orbit")
	if b.cds.size() > 40:
		for key2: int in b.cds.keys():
			if G.t >= float(b.cds[key2]):
				b.cds.erase(key2)


# --- 배수진: missing health is damage ------------------------------------------------------------------------

class StandState:
	var pct: int = -1
	var beat: float = 0.0


static func _laststand(p: Player) -> void:
	var st := StandState.new()
	var g := glyph_of(&"laststand")
	var on_update := func(dt: float) -> void:
		var frac := clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0)
		# +0.8 % per 1 % missing HP: +50 % at 37.5 % HP or less
		var pct := int(round(minf(STAND_MAX, (1.0 - frac) * 100.0 * STAND_PER_PCT)))
		if pct != st.pct:
			st.pct = pct
			p.stats.add(&"prism_laststand", &"dmg_mul", pct * 0.01, "buff")     # same id: replaces the old value
			p.set_buff(&"prism_laststand", g, HOLD, pct)
		if frac < STAND_BEAT_BELOW and not p.dead:
			st.beat -= dt
			if st.beat <= 0.0:
				st.beat = lerpf(0.55, 0.95, frac / STAND_BEAT_BELOW)
				Sfx.play(&"heartbeat", 0.8)
				_fx_laststand_beat(frac)
				_pulse(p, &"laststand")
		else:
			st.beat = 0.0
	var on_draw := func(ci: CanvasItem, _j: Rig.Joints) -> void:
		if not p.dead:
			_draw_laststand(ci, st.pct)
	p.on(&"update", on_update, &"prism")
	p.on(&"draw_back", on_draw, &"prism")
	on_update.call(0.0)


# --- 파열: a crit bursts over everything around its target --------------------------------------------------

class FrameCount:
	var frame: int = -1
	var n: int = 0


static func _burst(p: Player) -> void:
	# its own crit chance, so the prism is worth taking before any 예리 card
	p.stats.add(&"prism_burst", &"crit", BURST_CRIT, "card")
	var st := FrameCount.new()
	var on_crit := func(h: Hit, e: Enemy) -> void:
		# direct crits only: a burst never bursts again, and repeats (쌍격, 잔영) do not add more
		if h.echo or not h.is_direct():
			return
		if st.frame != G.frame:
			st.frame = G.frame
			st.n = 0
		if st.n >= BURST_PER_FRAME:
			return
		st.n += 1
		var at := e.position
		var key := e.get_instance_id()
		# the share is of what was dealt; the burst goes through the damage multiplier again, so take it out
		var amount := h.amount * BURST_SHARE / maxf(p.stats.get_stat(&"dmg_mul"), 0.01)
		p.world.defer(0.0, func() -> void: _burst_fire(p, key, at, amount))
	p.on(&"crit", on_crit, &"prism")


static func _burst_fire(p: Player, enemy_id: int, at: Vector2, amount: float) -> void:
	if p.dead:
		return
	var r := BURST_R * p.area()
	var main := instance_from_id(enemy_id) as Enemy
	var list: Array[Enemy] = []
	for o in p.world.enemies_in_circle(at, r):
		if o != main:
			list.append(o)
	_fx_burst(at, r, not list.is_empty())
	if list.is_empty():
		return
	var h := Hit.make(&"proc", 0.0, &"proc").with_knock(18.0).with_tag(&"prism_burst").as_explosion()
	h.flat = amount
	h.origin = at
	h.can_crit = false
	p.world.strike_list(list, h)
	_sfx(p, &"mark_pop", 0.5, 1.3)
	_pulse(p, &"burst")


# --- 광란: every takedown speeds the hero up -----------------------------------------------------------------

class StackState:
	var n: int = 0
	var until: float = -1.0


static func _frenzy(p: Player) -> void:
	Growth.attach(p)                 # &"takedown" comes from there: kills, and bosses by HP steps
	var st := StackState.new()
	var g := glyph_of(&"frenzy")
	var on_take := func(_e: Enemy) -> void:
		var had := st.n if G.t < st.until else 0
		st.n = mini(FRENZY_MAX, had + 1)
		st.until = G.t + FRENZY_TIME
		p.stats.add(&"prism_frenzy", &"aspd", FRENZY_PER * st.n, "buff", st.until)      # same id: replaces the old value
		p.set_buff(&"prism_frenzy", g, FRENZY_TIME, st.n)
		if st.n > had:
			_sfx(p, &"level_tick", 0.5, 1.0 + 0.12 * st.n)
			_fx_frenzy_up(p, st.n)
			_pulse(p, &"frenzy")
	var on_draw := func(ci: CanvasItem, _j: Rig.Joints) -> void:
		if G.t < st.until and not p.dead:
			_draw_frenzy(ci, st.n, (st.until - G.t) / FRENZY_TIME)
	p.on(&"takedown", on_take, &"prism")
	p.on(&"draw_back", on_draw, &"prism")


# --- 충전: basic hits wind the skills back up ----------------------------------------------------------------

static func _charge(p: Player) -> void:
	var st := ReadyState.new()
	var on_connect := func(_h: Hit, _e: Enemy) -> void:
		# once per swing that hits
		var has_sub := not p.sub_skill.is_empty()
		if p.cd_skill.ready() and (not has_sub or p.cd_sub.ready()):
			return
		p.cd_skill.refund(CHARGE_REFUND)
		if has_sub:
			p.cd_sub.refund(CHARGE_REFUND)
		_fx_charge_tick(p)
		_pulse(p, &"charge")
	var on_update := func(_dt: float) -> void:
		_watch_ready(p, st)
	p.on(&"basic_connect", on_connect, &"prism")
	p.on(&"update", on_update, &"prism")


# --- 결정 방벽: a shield that returns after 7 quiet seconds and bursts when it breaks ---------------------------

class BarrierState:
	var last_hurt: float = -99.0
	var mine: bool = false           # the shield now on the player was raised by this prism
	var up_at: float = -9.0


## Quiet seconds the 결정 방벽 has counted so far (FightSave: a broken shield must not come back because the
## run was left and resumed).
static func barrier_calm(p: Player) -> float:
	var st: Variant = p.vars.get(&"barrier_state")
	return clampf(G.t - (st as BarrierState).last_hurt, 0.0, BARRIER_WAIT) if st is BarrierState else 0.0


static func set_barrier_calm(p: Player, calm: float) -> void:
	var st: Variant = p.vars.get(&"barrier_state")
	if not (st is BarrierState):
		return
	(st as BarrierState).last_hurt = G.t - calm
	if p.shield <= 0.0:
		(st as BarrierState).mine = false
		p.set_buff(&"prism_barrier", glyph_of(&"barrier"), maxf(BARRIER_WAIT - calm, 0.0), 0)


static func _barrier(p: Player) -> void:
	var st := BarrierState.new()
	p.vars[&"barrier_state"] = st
	var g := glyph_of(&"barrier")
	var raise_it := func() -> void:
		if p.dead:
			return
		var had := p.shield
		p.add_shield(p.max_hp * BARRIER_FRAC)
		st.mine = true
		p.set_buff(&"prism_barrier", g, HOLD, 1)
		if p.shield > had + 0.5:
			st.up_at = G.t
			_sfx(p, &"shield_up", 0.8, 1.0, true)
			_fx_barrier_up(p)
			_pulse(p, &"barrier")
	var on_stage := func(_stage: int) -> void:
		raise_it.call()
	var on_update := func(_dt: float) -> void:
		if G.t - st.last_hurt >= BARRIER_WAIT and p.shield < p.max_hp * BARRIER_FRAC - 0.5:
			raise_it.call()
	var on_hurt := func(_h: Hit) -> void:
		st.last_hurt = G.t
		if p.shield <= 0.0:
			p.set_buff(&"prism_barrier", g, BARRIER_WAIT, 0)      # recharge timer
	var on_break := func(_h: Hit) -> void:
		if not st.mine:
			return
		st.mine = false
		p.armor_until = maxf(p.armor_until, G.t + BARRIER_ARMOR)  # super armor, the breaking hit included
		G.haptic(2)
		_sfx(p, &"shield_break", 0.9, 1.0, true)
		_fx_barrier_break(p)
		_pulse(p, &"barrier")
		_nova(p, BARRIER_R, BARRIER_MULT, BARRIER_STUN, BARRIER_KNOCK, &"prism_barrier")
	var on_draw := func(ci: CanvasItem) -> void:
		if st.mine and p.shield > 0.0 and not p.cloaked:
			_draw_barrier(ci, p.shield / maxf(p.max_hp * BARRIER_FRAC, 1.0), G.t - st.up_at)
	p.on(&"stage_start", on_stage, &"prism")
	p.on(&"update", on_update, &"prism")
	p.on(&"hurt", on_hurt, &"prism")
	p.on(&"shield_break", on_break, &"prism")
	p.on(&"draw_world", on_draw, &"prism")


# --- 불사: death is refused once; beating a boss readies it again -------------------------------------------------------------------

class OnceState:
	var armed: bool = true


static func _undying(p: Player) -> void:
	var st := OnceState.new()
	p.vars[&"undying_once"] = st         # the Director stores whether it is spent (a resumed run must not get it back)
	var g := glyph_of(&"undying")
	p.set_buff(&"prism_undying", g, HOLD, 1)
	var on_stage := func(stage: int) -> void:
		# ready again on the stage after every boss
		if stage <= 1 or not Cfg.is_boss_stage(stage - 1):
			return
		st.armed = true
		p.set_buff(&"prism_undying", g, HOLD, 1)
	var on_fatal := func(_h: Hit) -> bool:
		if not st.armed:
			return false
		st.armed = false
		p.hp = p.max_hp * UNDYING_HP
		p.set_invuln(UNDYING_INVULN)
		p.set_buff(&"prism_undying", g, HOLD, 0)
		p.world.add_slowmo(0.25, UNDYING_SLOW)
		G.haptic(3)
		_sfx(p, &"revive", 1.0, 1.0, true)
		_fx_undying(p)
		_pulse(p, &"undying")
		_nova(p, UNDYING_R, UNDYING_MULT, 0.0, UNDYING_KNOCK, &"prism_undying")
		return true
	p.on(&"stage_start", on_stage, &"prism")
	p.on(&"fatal", on_fatal, &"prism")


# --- 응징: every hit taken is answered ------------------------------------------------------------------------

class IcdState:
	var ready_at: float = -99.0


static func _retaliate(p: Player) -> void:
	p.stats.add(&"prism_retaliate", &"taken_mul", RETAL_TAKEN, "card")
	var st := IcdState.new()
	var g := glyph_of(&"retaliate")
	var on_hurt := func(_h: Hit) -> void:
		if G.t < st.ready_at:
			return
		st.ready_at = G.t + RETAL_ICD
		p.set_buff(&"prism_retaliate", g, RETAL_ICD, 1)
		G.haptic(2)
		_sfx(p, &"flurry_end", 0.7, 1.25, true)
		_fx_retaliate(p)
		_pulse(p, &"retaliate")
		_nova(p, RETAL_R, RETAL_MULT, RETAL_STUN, RETAL_KNOCK, &"prism_retaliate")
	p.on(&"hurt", on_hurt, &"prism")


# ======== LOOK ========
# Everything below is placeholder look: the art pass rewrites it and nothing above it. Prism effects
# are iridescent — the three hard Pal.PRISM bands on dark — so a prism proc never reads as a job effect.

const BLADE_LIFT := 40.0            # the orbiting blade is drawn this high above its ground point

static var _fx_frame: int = -1      # throttle for effects that can fire many times on one frame
static var _fx_frame_n: int = 0


static func _c(k: int) -> Color:
	return Pal.PRISM[posmod(k, 3)]


## How 균열 and the 처형 weak-point show above an enemy (the shared stack pips).
static func _look_stack_styles() -> void:
	Enemy.STACK_STYLE[&"prism_rift"] = {"shape": "tick", "col": Pal.PRISM[1]}       # +20 % taken
	Enemy.STACK_STYLE[&"prism_execute"] = {"shape": "dot", "col": Pal.CRIT}


## True for the first `cap` calls on a frame: keeps mass procs (an AoE that executes ten enemies) cheap.
static func _fx_budget(cap: int) -> bool:
	if _fx_frame != G.frame:
		_fx_frame = G.frame
		_fx_frame_n = 0
	_fx_frame_n += 1
	return _fx_frame_n <= cap


# --- shape kit ---

static func _poly(ci: CanvasItem, pts: PackedVector2Array, w: float, col: Color) -> void:
	if w < 0.5:
		return
	for i in pts.size() - 1:
		Ink.stroke(ci, pts[i], pts[i + 1], w, col)


## A crescent with a dark edge and three hard colour bands in its belly.
static func _band_crescent(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, thick: float, squash: float = 1.0) -> void:
	if absf(a1 - a0) < 0.02 or thick <= 0.8:
		return
	Ink.crescent(ci, c, r, a0, a1, thick, Pal.DARK, 0.6, 14, squash)
	for k in 3:
		var f := 0.22 + 0.2 * k
		Ink.crescent(ci, c, r - thick * f, lerpf(a0, a1, 0.08 + 0.05 * k), lerpf(a0, a1, 0.94 - 0.05 * k), thick * 0.18, _c(k), 0.6, 12, squash)


## Three concentric hard bands.
static func _band_ring(ci: CanvasItem, c: Vector2, r: float, w: float, squash: float = 1.0) -> void:
	for k in 3:
		Ink.ring(ci, c, maxf(1.0, r - w * 1.1 * k), w, _c(k), squash)


## A straight dark cut with a three-band core, centred on `at` along unit vector `d`.
static func _band_cut(ci: CanvasItem, at: Vector2, d: Vector2, half: float, w: float) -> void:
	if w < 0.6:
		return
	var a := at - d * half
	var b := at + d * half
	Ink.taper(ci, a, at, 0.6, w, Pal.DARK)
	Ink.taper(ci, at, b, w, 0.6, Pal.DARK)
	var n := d.orthogonal()
	var bw := w * 0.2
	for k in 3:
		var o := n * (float(k) - 1.0) * bw * 1.1
		Ink.seg(ci, a.lerp(at, 0.3) + o, b.lerp(at, 0.3) + o, bw, _c(k))


# --- shared effects ---

## Expanding ring of three hard bands (one Fx shape). squash < 1 lays it on the ground.
static func _fx_ring(pos: Vector2, r0: float, r1: float, life: float = 0.26, width: float = 4.0, squash: float = 0.5, ground: bool = false) -> void:
	var draw_it := func(ci: CanvasItem, u: float) -> void:
		_band_ring(ci, pos, lerpf(r0, r1, Mx.ease(Mx.E.OUT_CUBIC, u)), maxf(0.8, width * (1.0 - u)), squash)
	G.fx.custom(draw_it, life, ground)


## A banded crescent that sweeps out fast and trails off (one Fx shape).
static func _fx_crescent(c: Vector2, ang: float, r: float, arc: float, thick: float, life: float = 0.16, sweep: float = 1.0) -> void:
	var draw_it := func(ci: CanvasItem, u: float) -> void:
		var head := Mx.ease(Mx.E.OUT_CUBIC, minf(1.0, u / 0.45))
		var tail := Mx.ease(Mx.E.IN_QUAD, u)
		var a0 := ang - arc * 0.5 * sweep
		_band_crescent(ci, c, r, a0 + arc * tail * sweep, a0 + arc * head * sweep, thick * (1.0 - u * 0.35))
	G.fx.custom(draw_it, life)


## A banded straight cut that snaps out and thins (one Fx shape).
static func _fx_cut(at: Vector2, dir: Vector2, half: float, width: float = 9.0, life: float = 0.14) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var draw_it := func(ci: CanvasItem, u: float) -> void:
		_band_cut(ci, at, d, half * (0.5 + 0.5 * minf(1.0, u / 0.2)), width * (1.0 - u))
	G.fx.custom(draw_it, life)


## A few sparks in each band colour.
static func _fx_sparks(pos: Vector2, dir: Vector2, n_each: int, speed: float = 420.0, spread: float = 0.7) -> void:
	for k in 3:
		G.fx.sparks(pos, dir, n_each, _c(k), speed, spread, 0.22, 3.0)


## The shockwave of a defensive prism leaving the hero (결정 방벽 / 불사 / 응징), at the moment it hits.
static func _fx_nova(c: Vector2, r: float) -> void:
	# a true circle: what the ring covers is what was hit
	G.fx.ring(c, r * 0.25, r, 0.28, Pal.DARK, 14.0, 1.0)
	_fx_ring(c, r * 0.2, r - 9.0, 0.3, 7.0, 1.0)
	G.fx.shake(0.3)


# --- 쌍격 ---

## The second hit of a 쌍격 lands on enemy `e` (index = which target of this repeat, 0 first).
static func _fx_twin(e: Enemy, dir: Vector2, index: int) -> void:
	if index >= 4:
		return
	var d := dir.rotated(0.6) if dir != Vector2.ZERO else Vector2.RIGHT
	_fx_crescent(e.chest() - d * 50.0, d.angle(), 60.0, 2.2, 17.0, 0.18, -1.0)


# --- 과부하 ---

## A skill is cast while 과부하 is held.
static func _fx_overload_cast(p: Player) -> void:
	_fx_ring(p.position, 14.0, 84.0, 0.24, 5.0, 0.5, true)


## A skill has just come off cooldown.
static func _fx_overload_ready(p: Player) -> void:
	_fx_ring(p.position, 44.0, 16.0, 0.22, 4.0, 0.5, true)


# --- 검기 ---

## The wave leaves the hero: give the projectile its look.
static func _fx_wave_launch(p: Player, pr: Projectile, dir: Vector2) -> void:
	pr.draw_fn = func(ci: Projectile) -> void: _draw_wave(ci)
	pr.glow_col = Pal.a(Pal.PRISM[0], 0.5)
	pr.col = Pal.PRISM[0]
	_fx_crescent(p.chest() + dir * 10.0, dir.angle(), 40.0, 1.9, 10.0, 0.12)


## The wave cuts through one enemy.
static func _fx_wave_hit(target: Actor, dir: Vector2) -> void:
	if _fx_budget(4):
		_fx_cut(target.chest(), dir.orthogonal(), 30.0, 8.0, 0.12)


static func _draw_wave(pr: Projectile) -> void:
	var d := pr.vel.normalized()
	var n := d.orthogonal()
	var c := Vector2(0.0, -pr.height)
	var r := pr.radius * 1.24                    # arc radius: the crescent is as tall as the hit circle
	var open := 1.15 * minf(1.0, 0.4 + pr.age / 0.05)
	var back := minf(pr.travelled, 96.0)
	for k in 3:
		var side := float(k) - 1.0
		var o := c - d * r * 0.35 + n * side * r * 0.5
		Ink.taper(pr, o, o - d * back * (1.0 - 0.35 * absf(side)), 3.0, 0.6, _c(k))
	_band_crescent(pr, c - d * r * 0.7, r, d.angle() - open, d.angle() + open, r * 0.5)
	Ink.ellipse(pr, Vector2.ZERO, pr.radius * 0.8, pr.radius * 0.28, Pal.a(Pal.DARK, 0.14))


# --- 뇌정 ---

## A bolt strikes ground point `at` (first = the first bolt of the cast: the only one with an impact frame).
static func _fx_bolt(at: Vector2, first: bool) -> void:
	# a jagged vertical polyline from above the screen down to the ground point
	var pts := PackedVector2Array()
	var steps := 7
	var top := 640.0
	var lean := G.rng_fx.randf_range(-70.0, 70.0)
	for i in steps + 1:
		var f := float(i) / float(steps)
		var jag := 0.0
		if i > 0 and i < steps:
			jag = (1.0 if i % 2 == 0 else -1.0) * G.rng_fx.randf_range(12.0, 30.0)
		pts.append(at + Vector2(lean * (1.0 - f) + jag, -top * (1.0 - f)))
	var draw_it := func(ci: CanvasItem, u: float) -> void:
		var k := 1.0 - u
		_poly(ci, pts, 19.0 * k + 2.0, Pal.DARK)
		_poly(ci, pts, 15.0 * k, _c(2))
		_poly(ci, pts, 10.0 * k, _c(1))
		_poly(ci, pts, 5.5 * k, _c(0))
		if u < 0.4:
			_poly(ci, pts, 2.0, Pal.LIGHT)
	G.fx.custom(draw_it, 0.2)
	G.fx.blast(at, 46.0, 0.2, Pal.DARK, 0.5)
	_fx_ring(at, 20.0, 110.0, 0.28, 6.0, 0.5)
	_fx_sparks(at + Vector2(0, -16), Vector2.ZERO, 4, 520.0, 3.2)
	G.fx.crack(at, 48.0, 5, 2.5)
	G.fx.shake(0.4 if first else 0.2)
	if first:
		G.fx.impact_frame(2)
		G.fx.flash(Pal.LIGHT, 0.45, 0.09)


## The bolt forks from `at` to enemy `e` (k = 0..2).
static func _fx_fork(at: Vector2, e: Enemy, k: int) -> void:
	var from := at + Vector2(0, -40)
	G.fx.bolt(from, e.chest(), Pal.DARK, 6.0, 0.16)
	G.fx.bolt(from, e.chest(), _c(k), 3.0, 0.2)


# --- 필살 ---

## The third counted hit landed: the next basic is the finisher.
static func _fx_finisher_armed(p: Player) -> void:
	_fx_ring(p.chest(), 30.0, 8.0, 0.2, 4.0, 1.0)


## The finisher connects with its first target (the hitstop and haptics are in the logic).
static func _fx_finisher_hit(p: Player, e: Enemy, h: Hit) -> void:
	var at := e.chest()
	var d := h.dir if h.dir != Vector2.ZERO else (e.position - p.position).normalized()
	if d == Vector2.ZERO:
		d = Vector2(p.facing, 0)
	_fx_cut(at, d.rotated(0.5), 120.0, 15.0, 0.2)
	_fx_cut(at, d.rotated(-0.5), 120.0, 15.0, 0.2)
	_fx_sparks(at, d, 4, 640.0, 0.9)
	G.fx.impact_frame(2)
	G.fx.zoom_punch(0.07)
	G.fx.shake(0.4)


## Weapon glint while armed: a four-point star twinkling on the weapon hand (figure space).
static func _draw_finisher_glint(ci: CanvasItem, j: Rig.Joints) -> void:
	var c := j.hand(true) + j.weapon_dir(true) * 10.0
	var tw := 0.8 + 0.2 * sin(G.rt * 18.0)
	var a := 30.0 * tw
	for i in 4:
		var d := Vector2.RIGHT.rotated(PI * 0.5 * i)
		Ink.taper(ci, c, c + d * (a + 5.0), 11.0, 1.0, Pal.DARK)
	for i in 4:
		var d2 := Vector2.RIGHT.rotated(PI * 0.5 * i + PI * 0.25)
		Ink.taper(ci, c, c + d2 * a * 0.55, 7.0, 0.8, Pal.DARK)
	for i in 4:
		var d3 := Vector2.RIGHT.rotated(PI * 0.5 * i)
		Ink.taper(ci, c, c + d3 * a, 5.5, 0.6, _c(i))
	Ink.ring(ci, c, 13.0 + 5.0 * tw, 2.5, _c(int(G.rt * 9.0)))
	Ink.disc(ci, c, 4.5, Pal.LIGHT)


# --- 균열 ---

## 균열 opens on enemy `e` (first application; refreshes are silent — the crack stays on the body).
static func _fx_rift(e: Enemy) -> void:
	if _fx_budget(4):
		_fx_sparks(e.chest(), Vector2.ZERO, 2, 300.0, 3.2)


## The cracks on every enemy that carries 균열 (world space; drawn above the actors).
static func _draw_rifts(m: RiftMarks) -> void:
	var shown := 0
	for key: int in m.marks:
		var e := instance_from_id(key) as Enemy
		if e == null or e.dead:
			continue
		shown += 1
		if shown > 16:
			break
		var age := G.t - float(m.marks[key])
		var k := (e.radius + 8.0) * e.draw_scale * (1.0 + 0.7 * maxf(0.0, 1.0 - age / 0.14))
		var flip := -1.0 if e.seed_id % 2 == 0 else 1.0
		var c := e.chest()
		var pts := PackedVector2Array()
		for q in CRACK:
			pts.append(c + Vector2(q.x * k * flip, q.y * k))
		_poly(m, pts, 7.0, Pal.DARK)
		for band in 3:
			var o := Vector2((float(band) - 1.0) * 1.8, 0.0)
			for i in pts.size() - 1:
				Ink.seg(m, pts[i] + o, pts[i + 1] + o, 1.8, _c(band))
		# two short side cracks
		Ink.stroke(m, pts[1], pts[1] + Vector2(-0.55 * k * flip, 0.1 * k), 3.0, Pal.DARK)
		Ink.stroke(m, pts[3], pts[3] + Vector2(0.6 * k * flip, -0.12 * k), 3.0, Pal.DARK)


# --- 섬광 질주 ---

## An iridescent afterimage where the run that makes the cut ends (k = 0..2).
static func _fx_flash_ghost(p: Player, k: int) -> void:
	G.fx.ghost(p, 0.3, _c(k), 0.6)


## The run is long enough: the cut hangs in the air along the path for 0.15 s.
static func _fx_flash_hang(from: Vector2, to: Vector2) -> void:
	var up := Vector2(0, -46)
	var n := (to - from).normalized().orthogonal()
	for k in 3:
		var o := n * (float(k) - 1.0) * 4.0
		G.fx.line(from + up + o, to + up + o, _c(k), 3.5, 0.2)


## The delayed cut lands along the path that was run.
static func _fx_flash_cut(from: Vector2, to: Vector2, hit_any: bool) -> void:
	var up := Vector2(0, -46)
	var dir := (to - from).normalized()
	var a := from - dir * 10.0
	var b := to + dir * 14.0
	G.fx.thrust(a + up, b + up, 24.0, Pal.DARK, 0.16)
	_fx_cut((a + b) * 0.5 + up, dir, a.distance_to(b) * 0.5 + 16.0, 15.0, 0.22)
	if hit_any:
		_fx_sparks((from + to) * 0.5 + up, dir, 3, 560.0, 0.5)


## The cut hit something: the next one comes 30 % sooner.
static func _fx_flash_refund(p: Player) -> void:
	_fx_ring(p.position, 34.0, 12.0, 0.2, 3.0, 0.5, true)


# --- 처형 ---

## A boss / elite dropped to 35 % HP: from now on it takes +50 %.
static func _fx_execute_mark(e: Enemy) -> void:
	var at := e.chest()
	G.fx.line(at + Vector2(-70, -26), at + Vector2(70, 26), Pal.CRIT, 5.0, 0.22)
	G.fx.text(at + Vector2(0, -64), "피해 +50%", Pal.CRIT, 22, 0.9)


## Enemy `e` is executed at 20 % HP.
static func _fx_execute(e: Enemy) -> void:
	var at := e.chest()
	if not _fx_budget(3):
		G.fx.sparks(at, Vector2.ZERO, 3, Pal.CRIT, 320.0, 3.2, 0.2, 3.0)
		return
	var d := Vector2(1.0, -0.42).normalized() * (1.0 if e.seed_id % 2 == 0 else -1.0)
	_fx_cut(at, d, 92.0, 7.0, 0.2)
	G.fx.star(at, 44.0, 7, Pal.CRIT, 0.14)
	G.fx.ink_burst(at, 9, Pal.CRIT, 320.0, 6.0, 0.4)


# --- 칼날 궤도 ---

## A blade touches enemy `e` (tint = which blade).
static func _fx_orbit_hit(e: Enemy, dir: Vector2, tint: int) -> void:
	G.fx.sparks(e.chest(), dir, 3, _c(tint), 380.0, 0.6, 0.18, 3.0)


static func _draw_blade(b: OrbitBlade) -> void:
	var up := Vector2(0.0, -BLADE_LIFT)
	# trail: three hard bands along the orbit behind the blade (the orbit centre in blade space)
	var centre := up - Vector2(cos(b.ang), sin(b.ang)) * b.orbit_r
	for k in 3:
		var rr := b.orbit_r * (1.0 + (float(k) - 1.0) * 0.05)
		Ink.ring(b, centre, rr, 3.5, _c(k + b.index), 1.0, b.ang - 0.8 + 0.12 * k, b.ang - 0.1, 8)
	# the blade: a dark wedge pointing along the travel direction, as wide as its touch radius
	var d := Vector2(-sin(b.ang), cos(b.ang))
	var n := d.orthogonal()
	var tip := up + d * 24.0
	var tail := up - d * 16.0
	Ink.quad(b, tip, up + n * 9.0, tail, up - n * 9.0, Pal.DARK)
	Ink.seg(b, tail.lerp(tip, 0.25), tip - d * 5.0, 2.2, Pal.LIGHT)
	Ink.ellipse(b, Vector2.ZERO, 11.0, 4.5, Pal.a(Pal.DARK, 0.16))


static func _glow_blade(ci: CanvasItem, b: OrbitBlade) -> void:
	if b.visible:
		Ink.glow(ci, Vector2(0.0, -BLADE_LIFT), 30.0, Pal.a(_c(b.index), 0.45))


# --- 배수진 ---

## A heartbeat under 40 % HP (frac = current HP fraction).
static func _fx_laststand_beat(frac: float) -> void:
	G.fx.vignette(0.2 + 0.18 * (1.0 - frac / STAND_BEAT_BELOW), 1.3)


## Aura behind the hero, growing with the bonus (figure space; pct = 0..50).
static func _draw_laststand(ci: CanvasItem, pct: int) -> void:
	if pct < 3:
		return
	var k := pct / STAND_MAX
	var throb := 0.5 + 0.5 * sin(G.t * (5.0 + 7.0 * k))
	# the hero's side is never the danger red: the prism's own band on the ground, the flames in ink
	_band_ring(ci, Vector2.ZERO, 22.0 + 12.0 * k, 2.0 + 3.5 * k + throb * 1.5 * k, 0.42)
	var n := 3 + int(k * 4.0)
	var half := 20.0 + 9.0 * k
	for i in n:
		var ph := fmod(G.t * (0.9 + 0.13 * i) + i * 0.37, 1.0)
		var x := lerpf(-half, half, float(i) / float(n - 1)) + sin(G.t * 3.0 + i) * 2.0
		var y := -6.0 - ph * (52.0 + 44.0 * k)
		var tall := (12.0 + 22.0 * k) * (1.0 - ph)
		var w := (2.5 + 3.5 * k) * (1.0 - ph)
		if w > 0.5:
			Ink.taper(ci, Vector2(x, y), Vector2(x, y - tall), w, 0.6, Pal.DARK)


# --- 파열 ---

## A crit bursts at ground point `at` over radius `r` (any = it reached someone).
static func _fx_burst(at: Vector2, r: float, any: bool) -> void:
	if not _fx_budget(3):
		return
	_fx_ring(at, r * 0.3, r, 0.2, 5.0, 1.0)
	if any:
		G.fx.star(at + Vector2(0, -30), r * 0.55, 6, Pal.CRIT, 0.12)


# --- 광란 ---

## A takedown adds a 광란 stack (n = 1 .. 5).
static func _fx_frenzy_up(p: Player, n: int) -> void:
	_fx_ring(p.position, 14.0, 36.0 + 9.0 * n, 0.2, 3.0, 0.5, true)


## Speed streaks behind the hero, one per stack, shortening as the stacks run out (figure space).
static func _draw_frenzy(ci: CanvasItem, n: int, left: float) -> void:
	for i in n:
		var y := -16.0 - 13.0 * i
		var x0 := -18.0 - 3.0 * (i % 2)
		var far := (22.0 + 7.0 * n) * clampf(left * 1.4, 0.25, 1.0) + 4.0 * sin(G.t * 21.0 + i * 1.7)
		Ink.taper(ci, Vector2(x0, y), Vector2(x0 - far - 3.0, y), 6.0, 1.0, Pal.DARK)
		Ink.taper(ci, Vector2(x0, y), Vector2(x0 - far, y), 3.0, 0.6, _c(i))


# --- 충전 ---

## A basic hit wound the skills back by a second.
static func _fx_charge_tick(p: Player) -> void:
	if _fx_budget(2):
		G.fx.sparks(p.hand_world(true), Vector2.UP, 2, _c(G.frame), 240.0, 0.9, 0.16, 2.5)


# --- 결정 방벽 ---

## The shield forms around the hero.
static func _fx_barrier_up(p: Player) -> void:
	_fx_ring(p.chest(), 90.0, 46.0, 0.2, 4.0, 1.3)


## The shield shatters (the nova that follows is _fx_nova).
static func _fx_barrier_break(p: Player) -> void:
	var c := p.chest()
	for k in 3:
		G.fx.shards(c, 5, _c(k), 520.0, 11.0)
	G.fx.shake(0.45)


## Angular plates around the hero while the shield holds: one side of the crystal shell per sixth of
## the shield that is left (player-local space; age = seconds since it formed).
static func _draw_barrier(ci: CanvasItem, frac: float, age: float) -> void:
	var pop := 1.0 + 0.6 * maxf(0.0, 1.0 - age / 0.16)
	var sides := clampi(int(ceil(frac * 6.0)), 1, 6)
	var c := Vector2(0.0, -56.0 + sin(G.t * 2.6) * 1.5)
	for i in sides:
		Ink.stroke(ci, c + HEX[i] * pop, c + HEX[(i + 1) % 6] * pop, 8.0, Pal.DARK)
	for i in sides:
		var a := c + HEX[i] * pop
		var b := c + HEX[(i + 1) % 6] * pop
		Ink.seg(ci, a, b, 4.0, _c(i))
		Ink.seg(ci, a, a.lerp(c, 0.2), 2.5, _c(i))
		Ink.seg(ci, b, b.lerp(c, 0.2), 2.5, _c(i))


# --- 불사 ---

## Fatal damage is refused: the hero stands back up at 30 % HP (the nova that follows is _fx_nova).
## The one word on screen is kept: it happens once in several stages and must be understood.
static func _fx_undying(p: Player) -> void:
	G.fx.impact_frame(3)
	G.fx.zoom_punch(0.12)
	G.fx.shake(0.8)
	_fx_ring(p.chest(), 110.0, 30.0, 0.3, 5.0, 1.0)
	_fx_sparks(p.chest(), Vector2.ZERO, 5, 620.0, 3.2)
	G.fx.text(p.chest() + Vector2(0, -70), "불사", Pal.DARK, 34, 1.1)


# --- 응징 ---

## The hero was hit and answers (the nova that follows is _fx_nova).
static func _fx_retaliate(p: Player) -> void:
	G.fx.star(p.chest(), RETAL_R * p.area() * 0.9, 12, Pal.DARK, 0.16)
