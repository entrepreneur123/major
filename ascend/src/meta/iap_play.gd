class_name IapPlay
extends Node
## GOOGLE PLAY BILLING behind Iap: the phone's shop. It is made only when the phone has the plugin (make() is null without it), and
## does nothing but what the plugin's documentation says.
##
## Plugin: godot-sdk-integrations/godot-google-play-billing, version 3.3.0 (Play Billing Library 9.1.0), its class `BillingClient`.
## Written from its documentation and its source, and checked against a stand-in that answers as they say (store_check); tried once
## (2026-12-28) through the plugin's own BillingClient.gd with only the phone's half replaced. IT HAS NOT RUN ON A PHONE: no account, no
## article and no build of ours is in the store yet. Before the first sale it has to be tried once with a test buyer, and what the
## founder has to bring for that stands at the end of this text.
##
## A PURCHASE, from the payment to the end:
##   1. buy(): the store's own page opens over the game. An article can only be bought once its details were asked for.
##   2. the answer comes with on_purchase_updated; it may also come much later, or with the next start of the app: everything that is
##      paid and not finished is asked for at every start and every time the app comes back (query_purchases).
##   3. PENDING (cash in a shop, a parent's leave): nothing is handed out; it comes by itself as PURCHASED one day.
##   4. PURCHASED: Iap.grant() writes what it gives to the disk. ONLY WHEN THAT IS TRUE the store is told that it is done:
##      consume_purchase for what can be bought again, acknowledge_purchase for "once". Told neither within three days the store
##      gives the money back, so a full disk costs nobody anything.
##   A purchase is known by its token. The same one reported twice is handed out once (Iap.grant); and one that was handed out to the
##   account before this one, only that the store has not heard it yet, is closed and not given to the next account, too (_handed).
##
## THE FOUNDER HAS TO SUPPLY: a Play Console account with a merchant profile; one product (one-time, "INAPP") per Iap.LIST with exactly
## that id and price, switched on; the plugin's folder in res://addons, switched on in the project's plugins; "Use Gradle Build" in the
## export, the INTERNET permission, a signed build in a test track, and himself as licence tester.

const PLUGIN := "GodotGooglePlayBilling"
# The numbers of the plugin's BillingClient.BillingResponseCode, PurchaseState and ProductType. (Its class cannot be named here: this
# file has to compile in a project without the plugin.)
const OK := 0
const CANCELED := 1
const OWNED := 7
const NOT_OWNED := 8
const NO_NET: Array[int] = [2, 12, -1, -3]          # SERVICE_UNAVAILABLE, NETWORK_ERROR, SERVICE_DISCONNECTED, SERVICE_TIMEOUT
const PURCHASED := 1
const PENDING := 2
const INAPP := 0
const BACK := 6.0                      # the store's page has closed and it says nothing for so long: he turned round [s]
const AGAIN := 20.0                    # after a failed connection it is tried again at most this often [s]

const OFFLINE := "스토어에 연결하지 못했습니다. 인터넷을 확인해 주세요"
const FAILED := "결제가 되지 않았습니다. 돈은 나가지 않았습니다"
const BUSY := "앞의 결제가 아직 끝나지 않았습니다"
const WAITS := "아직 결제가 끝나지 않았습니다. 끝나면 저절로 들어옵니다"
const NO_ROOM := "저장 공간이 없어 아직 넣지 못했습니다. 공간을 비우고 다시 켜면 들어옵니다"

var _c: Object = null                  # the plugin's BillingClient
var _on := false                       # connected
var _asked := -1000.0                  # when the connection was last tried
var _tries := false                    # the connection or the prices are being asked for, and no answer has come
var _prices: Dictionary = {}           # id -> the store's own words for its price
var _want := ""                        # the article whose store page is open
var _back := INF                       # when the game came to the front again after it
var _done := Callable()
var _look := Callable()                # who asked for 구매 복원
var _given := 0                        # handed out since then
var _busy: Dictionary = {}             # token -> true: the store is being told that it is done
var _handed: Dictionary = {}           # token -> true: handed out since the app started, to whichever account that was


## The phone's shop, or null: this phone (or this build) has none.
static func make() -> IapPlay:
	if not Engine.has_singleton(PLUGIN):
		return null
	var s := Ads.plugin_class("BillingClient")
	return IapPlay.new(s.new()) if s != null else null


func _init(client: Object) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_c = client
	if _c is Node:
		add_child(_c)
	# (put off to the end of the frame: the plugin answers from wherever it is)
	_c.connected.connect(_connected, CONNECT_DEFERRED)
	_c.disconnected.connect(_lost, CONNECT_DEFERRED)
	_c.connect_error.connect(_no_connection, CONNECT_DEFERRED)
	_c.query_product_details_response.connect(_details, CONNECT_DEFERRED)
	_c.query_purchases_response.connect(_purchases, CONNECT_DEFERRED)
	_c.on_purchase_updated.connect(_updated, CONNECT_DEFERRED)
	_c.consume_purchase_response.connect(_finished, CONNECT_DEFERRED)
	_c.acknowledge_purchase_response.connect(_finished, CONNECT_DEFERRED)
	_reach()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _c != null:
		_back = G.rt
		look()


## (The store always answers a purchase. Should it not, the shop must not wait for ever: what is paid is handed out whenever it comes.)
func _process(_dt: float) -> void:
	if _want != "" and G.rt > _back + BACK:
		_answer(false, "")


# --- what Iap asks ---------------------------------------------------------------------------------------------

func ready() -> bool:
	return _on and not _prices.is_empty()


## The price as the store writes it, in the buyer's own currency ("" = not known yet).
func price(id: String) -> String:
	return String(_prices.get(id, ""))


func trying() -> bool:
	return _tries and G.rt - _asked < AGAIN


## Try again what is missing: the connection, the prices, purchases that are not finished. (The shop's page opens; the app comes back.)
## `now`: he presses 다시 시도, and is not told to wait for the next round.
func look(now: bool = false) -> void:
	if not _on:
		if now and not trying():
			_asked = -1000.0
		_reach()
		return
	if _prices.is_empty():
		_ask_prices()
	_c.query_purchases(INAPP)


func buy(id: String, done: Callable) -> void:
	Iap.why = ""
	if _want != "" or price(id) == "":
		Iap.why = OFFLINE if _want == "" else BUSY
		look()
		done.call(false)
		return
	_want = id
	_back = INF
	_done = done
	var r: Dictionary = _c.purchase(id)
	if int(r.get("response_code", -1)) != OK:
		_refused(int(r.get("response_code", -1)))


## done.call(n): n articles were found and handed out, 0 = nothing was missing, -1 = the store does not answer.
func restore(done: Callable) -> void:
	if not _on:
		_reach()
		done.call(-1)
		return
	_look = done
	_given = 0
	_c.query_purchases(INAPP)


# --- what the store answers -----------------------------------------------------------------------------------------

func _reach() -> void:
	if G.rt - _asked < AGAIN:
		return
	_asked = G.rt
	_tries = true
	_c.start_connection()


func _connected() -> void:
	_on = true
	_ask_prices()
	_c.query_purchases(INAPP)


func _lost() -> void:
	_on = false                        # (the plugin connects again by itself with the next question; look() asks one)
	_asked = -1000.0
	_busy.clear()                      # (what it was being told may not have arrived: it is told again)
	_tried()


func _no_connection(_code: int, _words: String) -> void:
	_on = false
	_tried()
	_answer(false, OFFLINE)


## An answer has come, good or bad: a page that shows prices shows what is so now.
func _tried() -> void:
	_tries = false
	Acct.changed.emit()


func _ask_prices() -> void:
	_tries = true
	_asked = G.rt
	var ids := PackedStringArray()
	for r in Iap.LIST:
		ids.append(String(r.id))
	_c.query_product_details(ids, INAPP)


func _details(r: Dictionary) -> void:
	for p: Dictionary in r.get("product_details", []) if int(r.get("response_code", -1)) == OK else []:
		var offers: Variant = p.get("one_time_purchase_offer_details_list")
		if offers is Array and not (offers as Array).is_empty():
			_prices[String(p.product_id)] = String(offers[0].formatted_price)
	_tried()


func _purchases(r: Dictionary) -> void:
	var ok := int(r.get("response_code", -1)) == OK
	if ok:
		for p: Dictionary in r.get("purchases", []):
			_take(p)
	if _look.is_valid():
		var ask := _look
		_look = Callable()
		ask.call(_given if ok else -1)


func _updated(r: Dictionary) -> void:
	var code := int(r.get("response_code", -1))
	if code != OK:
		_refused(code)
		return
	for p: Dictionary in r.get("purchases", []):
		_take(p)


## One purchase the store reports, new or old.
func _take(p: Dictionary) -> void:
	var token := String(p.get("purchase_token", ""))
	var state := int(p.get("purchase_state", 0))
	for id: String in p.get("product_ids", []):
		if token == "" or Iap.row(id).is_empty():
			continue
		if state == PENDING:
			if id == _want:
				_answer(false, WAITS)
			continue
		if state != PURCHASED:
			continue
		if _handed.has(token) and not bool(Iap.row(id).get("once", false)):
			_finish(id, token, false)
			continue
		var order := "play_" + token.sha256_text().substr(0, 32)
		var known: bool = Acct.d.orders.has(order)
		var ok := true
		for i in maxi(1, int(p.get("quantity", 1))):
			ok = Iap.grant(id, order if i == 0 else "%s_%d" % [order, i + 1]) and ok
		if ok:
			_handed[token] = true
			_given += 0 if known else 1
			if not known and id != _want and not _look.is_valid():
				Save.news.append("산 상품이 들어왔습니다: %s" % Iap.row(id).name)      # (it comes long after he paid: the home page says it)
			_finish(id, token, bool(p.get("is_acknowledged", false)))
		if id == _want and not (known and ok):       # (one he had long ago, that the store still held open, is not what he pays for now)
			_answer(ok, "" if ok else NO_ROOM)


## It is handed out and on the disk: the store may close it.
func _finish(id: String, token: String, told: bool) -> void:
	if _busy.has(token):
		return
	if not bool(Iap.row(id).get("once", false)):
		_busy[token] = true
		_c.consume_purchase(token)
	elif not told:
		_busy[token] = true
		_c.acknowledge_purchase(token)


## (It failed: the purchase stays open in the store's list, and the next look() tells the store again.)
func _finished(r: Dictionary) -> void:
	_busy.erase(String(r.get("token", "")))


func _refused(code: int) -> void:
	if code == OWNED:                  # paid for some other day and never finished: hand it out now
		_c.query_purchases(INAPP)
		_look = func(n: int) -> void: _answer(n > 0, OFFLINE if n < 0 else FAILED)
		_given = 0
	elif code == CANCELED:
		_answer(false, "")
	else:
		_answer(false, OFFLINE if code in NO_NET else FAILED)


func _answer(ok: bool, why: String) -> void:
	if _want == "":
		return
	_want = ""
	Iap.why = "" if ok else why
	var done := _done
	_done = Callable()
	done.call(ok)
