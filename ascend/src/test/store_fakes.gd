extends RefCounted
## Stand-ins for the two phone plugins, for store_check: they have the names, the arguments and the answers of the plugins' own
## documentation and source, and can be told to misbehave the way a phone does. Nothing of the game uses them.


## `BillingClient` of godot-google-play-billing 3.3.0. It answers a moment later, as the phone does (call_deferred).
class Billing extends Node:
	signal connected
	signal disconnected
	signal connect_error(response_code: int, debug_message: String)
	signal query_product_details_response(response: Dictionary)
	signal query_purchases_response(response: Dictionary)
	signal on_purchase_updated(response: Dictionary)
	signal consume_purchase_response(response: Dictionary)
	signal acknowledge_purchase_response(response: Dictionary)

	var net := true
	var how := "pay"                   # what the person does on the store's page: pay, cancel, pending, owned, silent
	var shelf: Array[Dictionary] = []  # what the store knows as bought and not consumed
	var calls: Array[String] = []
	var closed_unsaved := 0            # a purchase was closed that was not on the disk: money lost
	var deaf := false                  # the app was killed: nothing the store says arrives any more
	var _n := 0
	var tag := "t"

	func _say(sig: Signal, answer: Variant) -> void:
		(func() -> void:
			if not deaf:
				sig.emit(answer)).call_deferred()

	func start_connection() -> void:
		calls.append("connect")
		if net:
			(func() -> void: connected.emit()).call_deferred()
		else:
			(func() -> void: connect_error.emit(2, "no network")).call_deferred()

	func query_product_details(ids: PackedStringArray, _type: int) -> void:
		calls.append("details")
		if not net:
			_say(query_product_details_response, {"response_code": 12, "debug_message": "", "product_details": []})
			return
		var out: Array = []
		for id in ids:
			out.append({"product_id": id, "title": id, "one_time_purchase_offer_details_list": [{"formatted_price": "₩1,234", "price_amount_micros": 1234000000,
				"price_currency_code": "KRW"}]})
		_say(query_product_details_response, {"response_code": 0, "debug_message": "", "product_details": out})

	func query_purchases(_type: int, _suspended: bool = false) -> void:
		calls.append("purchases")
		_say(query_purchases_response, {"response_code": 0 if net else 2, "debug_message": "", "purchases": shelf.duplicate(true) if net else []})

	func purchase(id: String, _option: String = "", _offer: String = "", _personal: bool = false) -> Dictionary:
		calls.append("purchase " + id)
		if not net:
			return {"response_code": -1, "debug_message": "disconnected"}
		match how:
			"cancel":
				_say(on_purchase_updated, {"response_code": 1, "debug_message": "", "purchases": []})
			"owned":
				_say(on_purchase_updated, {"response_code": 7, "debug_message": "", "purchases": []})
			"broken":
				_say(on_purchase_updated, {"response_code": 6, "debug_message": "", "purchases": []})
			"silent":
				pass
			_:
				var p := put(id, 2 if how == "pending" else 1)
				_say(on_purchase_updated, {"response_code": 0, "debug_message": "", "purchases": [p.duplicate(true)]})
		return {"response_code": 0, "debug_message": ""}

	func put(id: String, state: int, quantity: int = 1) -> Dictionary:
		_n += 1
		var p := {"order_id": "GPA.%d" % _n, "purchase_token": "%s%d" % [tag, _n], "product_ids": [id], "purchase_state": state, "quantity": quantity,
			"is_acknowledged": false, "is_auto_renewing": false, "package_name": "", "purchase_time": 0, "signature": "", "original_json": ""}
		shelf.append(p)
		return p

	## Is what this purchase gives in the file on the disk?
	func _is_safe(token: String) -> bool:
		var cf := ConfigFile.new()
		if cf.load(Save.PATH) != OK:
			return false
		return var_to_str(cf.get_value("acct", "a", {})).contains("play_" + token.sha256_text().substr(0, 32))

	func consume_purchase(token: String) -> void:
		calls.append("consume " + token)
		if not _is_safe(token):
			closed_unsaved += 1
		if net:
			shelf = shelf.filter(func(p: Dictionary) -> bool: return p.purchase_token != token)
		_say(consume_purchase_response, {"response_code": 0 if net else 12, "debug_message": "", "token": token})

	func acknowledge_purchase(token: String) -> void:
		calls.append("acknowledge " + token)
		if not _is_safe(token):
			closed_unsaved += 1
		if net:
			for p in shelf:
				if p.purchase_token == token:
					p.is_acknowledged = true
		_say(acknowledge_purchase_response, {"response_code": 0 if net else 12, "debug_message": "", "token": token})


## The classes of godot-admob-plugin that AdsMob uses, by their own names.
class Phone extends RefCounted:             # what the ads' world is like just now
	static var log: Array[String] = []
	static var fill := true                 # an ad is there when one is asked for
	static var net := true
	static var status := 1                  # ConsentStatus: UNKNOWN 0, NOT_REQUIRED 1, REQUIRED 2, OBTAINED 3
	static var agrees := true               # ... to the form
	static var choice := 1                  # PrivacyOptionsRequirementStatus: UNKNOWN 0, NOT_REQUIRED 1, REQUIRED 2
	static var ads: Array[RewardedAd] = []

	static func fresh() -> void:
		log = []
		fill = true
		net = true
		status = 1
		agrees = true
		choice = 1
		ads = []
		UserMessagingPlatform.consent_information = Consent.new()

	static func named(what: String) -> Variant:
		return {"MobileAds": MobileAds, "RewardedAdLoader": RewardedAdLoader, "RewardedAdLoadCallback": RewardedAdLoadCallback,
			"OnUserEarnedRewardListener": OnUserEarnedRewardListener, "RequestConfiguration": RequestConfiguration, "AdRequest": AdRequest,
			"UserMessagingPlatform": UserMessagingPlatform, "ConsentRequestParameters": ConsentRequestParameters,
			"OnInitializationCompleteListener": OnInitializationCompleteListener}[what]


class RequestConfiguration extends RefCounted:
	var max_ad_content_rating := ""
	var tag_for_child_directed_treatment := -1
	var age_restricted_treatment := -1


class AdRequest extends RefCounted:
	pass


class ConsentRequestParameters extends RefCounted:
	var tag_for_under_age_of_consent := false


class OnInitializationCompleteListener extends RefCounted:
	var on_initialization_complete: Callable


class OnUserEarnedRewardListener extends RefCounted:
	var on_user_earned_reward: Callable


class RewardedAdLoadCallback extends RefCounted:
	var on_ad_loaded: Callable
	var on_ad_failed_to_load: Callable


class FullScreen extends RefCounted:
	var on_ad_dismissed_full_screen_content: Callable
	var on_ad_failed_to_show_full_screen_content: Callable


class MobileAds extends RefCounted:
	static func set_request_configuration(c: RequestConfiguration) -> void:
		Phone.log.append("config " + c.max_ad_content_rating)

	static func initialize(l: OnInitializationCompleteListener) -> void:
		Phone.log.append("init")
		(func() -> void: l.on_initialization_complete.call(null)).call_deferred()


class RewardedAd extends RefCounted:
	var full_screen_content_callback := FullScreen.new()
	var listener: OnUserEarnedRewardListener = null
	var dead := false

	func show(l: OnUserEarnedRewardListener) -> void:
		Phone.log.append("show")
		listener = l

	func destroy() -> void:
		dead = true

	func earn() -> void:
		listener.on_user_earned_reward.call(null)

	func close() -> void:
		full_screen_content_callback.on_ad_dismissed_full_screen_content.call()

	func fail() -> void:
		full_screen_content_callback.on_ad_failed_to_show_full_screen_content.call(null)


class RewardedAdLoader extends RefCounted:
	func load(_unit: String, _request: AdRequest, c: RewardedAdLoadCallback) -> void:
		Phone.log.append("load")
		(func() -> void:
			if not Phone.fill or not Phone.net:
				c.on_ad_failed_to_load.call(null)
				return
			var ad := RewardedAd.new()
			Phone.ads.append(ad)
			c.on_ad_loaded.call(ad)).call_deferred()


class Consent extends RefCounted:
	func update(_p: ConsentRequestParameters, ok: Callable, bad: Callable) -> void:
		Phone.log.append("consent")
		(func() -> void:
			if Phone.net:
				ok.call()
			else:
				bad.call(null)).call_deferred()

	func get_consent_status() -> int:
		return Phone.status

	func get_is_consent_form_available() -> bool:
		return Phone.status == 2

	func can_request_ads() -> bool:
		return Phone.status == 1 or Phone.status == 3

	func get_privacy_options_requirement_status() -> int:
		return Phone.choice


class Form extends RefCounted:
	func show(done: Callable) -> void:
		Phone.log.append("form")
		(func() -> void:
			Phone.status = 3 if Phone.agrees else 2
			done.call(null)).call_deferred()


class UserMessagingPlatform extends RefCounted:
	static var consent_information := Consent.new()

	static func load_consent_form(ok: Callable, _bad: Callable) -> void:
		(func() -> void: ok.call(Form.new())).call_deferred()

	static func show_privacy_options_form(done: Callable) -> void:
		Phone.log.append("choice")
		(func() -> void: done.call(null)).call_deferred()
