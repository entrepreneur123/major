class_name AdsMob
extends Node
## GOOGLE ADMOB behind Ads: rewarded ads on a phone. It is made only when the phone has the plugin (make() is null without it), and does
## nothing but what the plugin's documentation says.
##
## Plugin: poingstudios/godot-admob-plugin (Godot 4.5 or newer; its state of 2026-12-25), the classes MobileAds, RewardedAdLoader,
## RewardedAd, RequestConfiguration, UserMessagingPlatform and their listeners. Written from its documentation and its source, and
## checked against a stand-in that answers as they say (store_check); tried once (2026-12-28) through the plugin's own GDScript with only
## the phone's half replaced. IT HAS NOT RUN ON A PHONE.
##
## THE ORDER, once at the start of the app:
##   1. how the ads must be (FOR_CHILDREN, RATING): said before anything else, it holds for every ad.
##   2. the consent (UMP): asked for at every start. Where the law wants a form (EU, UK, ...) it is shown once, before the first ad is
##      even loaded; elsewhere nothing is seen. Without leave (can_request_ads) no ad is ever asked for.
##   3. initialize(), then ONE ad is loaded and kept ready: the button that offers it must not be a promise that takes ten seconds.
## After an ad was seen the next one is loaded. None came: again after RETRY seconds, each time twice as long. An ad older than OLD is
## worth nothing any more and a new one is loaded in its place.
##
## THE REWARD is given when the plugin says "earned" AND the ad has closed. Closed without it = broken off (Ads.show answers false).
## An ad that never says how it ended must not hold the page that asked for it for ever: BACK seconds after the game is in front again, or
## NEVER seconds after it was called if nothing ever came up, it is over, and what was earned until then counts.
##
## THE FOUNDER HAS TO SUPPLY: an AdMob account with this app in it; the app's id ("ca-app-pub-...~...") in Project Settings > Admob >
## General > Android and one REWARDED ad unit, its id ("ca-app-pub-.../...") in UNIT below (neither is a secret, both are in every copy
## of the app); a European consent message in AdMob > Privacy & messaging; the plugin's folder in res://addons with its Android files;
## "Use Gradle Build", minSdk 24, the INTERNET and AD_ID permissions; the answer to FOR_CHILDREN, which has to be the same as in the
## Play Console's "Target audience"; "contains ads" and the data safety form there.

const PLUGIN := "PoingGodotAdMob"
const UNIT := ""                       # the one place of the ad unit's id. "" = Google's own test ad in a test build, none in a real one
const UNIT_TEST := "ca-app-pub-3940256099942544/5224354917"     # Google's public id for trying it out (from the plugin's documentation)
const FOR_CHILDREN := false            # true: the app is for children under 13 (then no ad is chosen by what the player did elsewhere)
const RATING := "PG"                   # no ad above this: G, PG, T, MA
const RETRY := 30.0
const RETRY_MAX := 900.0
const OLD := 3300.0                    # [s]
const LATE := 0.6                      # "earned" may come a moment after "closed" [s]
const BACK := 6.0                      # (as long as IapPlay waits for the store) [s]
const NEVER := 90.0                    # longer than any rewarded ad: one that plays without the game going to the back is not cut off [s]
# UserMessagingPlatform's numbers (its classes cannot be named here: this file has to compile in a project without the plugin)
const FORM_REQUIRED := 2               # ConsentInformation.ConsentStatus.REQUIRED
const CHOICE_REQUIRED := 2             # ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED

var _k: Callable                       # name of a class of the plugin -> its script
var _ad: Object = null                 # the loaded RewardedAd
var _ad_at := 0.0
var _loading := false
var _up := false                       # initialize() was called
var _tries := 0
var _next := INF                       # when to load again
var _earned := false
var _done := Callable()
var _closed_at := INF
var _due := INF                        # by then the ad has to have said how it ended
var _nth := 0                          # which ad this is: what one says after it was given up must not end the next one
var _front := true                     # the game is what he sees (while an ad is up it is not)


static func make() -> AdsMob:
	if not Engine.has_singleton(PLUGIN) or unit() == "":
		return null
	for n: String in ["MobileAds", "RewardedAdLoader", "RewardedAdLoadCallback", "OnUserEarnedRewardListener", "RequestConfiguration",
			"AdRequest", "UserMessagingPlatform", "ConsentRequestParameters", "OnInitializationCompleteListener"]:
		if Ads.plugin_class(n) == null:
			return null
	return AdsMob.new(Ads.plugin_class)


static func unit() -> String:
	return UNIT if UNIT != "" else (UNIT_TEST if Ads.testing() else "")


func _init(classes: Callable) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_k = classes
	var c: Object = _k.call("RequestConfiguration").new()
	c.max_ad_content_rating = RATING
	if FOR_CHILDREN:
		c.tag_for_child_directed_treatment = 1            # TagForChildDirectedTreatment.TRUE
		if "age_restricted_treatment" in c:
			c.age_restricted_treatment = 1                # AgeRestrictedTreatment.CHILD: the same in the plugin's newest state
	_k.call("MobileAds").set_request_configuration(c)
	_consent()


# --- what Ads asks -------------------------------------------------------------------------------------------------------

func ready(_kind: StringName) -> bool:
	return _ad != null and not _done.is_valid()


func show(_kind: StringName, done: Callable) -> void:
	if not ready(_kind):
		done.call(false)
		return
	_done = done
	_earned = false
	_closed_at = INF
	_due = G.rt + NEVER
	var nth := _nth
	_ad.full_screen_content_callback.on_ad_dismissed_full_screen_content = func() -> void:
		if nth == _nth:
			_closed_at = G.rt
	_ad.full_screen_content_callback.on_ad_failed_to_show_full_screen_content = func(_e: Object) -> void:
		if nth == _nth:
			_over(false)
	var l: Object = _k.call("OnUserEarnedRewardListener").new()
	l.on_user_earned_reward = func(_item: Object) -> void:
		if nth == _nth:
			_earned = true
	_ad.show(l)


## Does the law give him the right to change his consent here? Then the settings show a row for it, and it opens the form.
func has_choice() -> bool:
	return int(_ump().get_privacy_options_requirement_status()) == CHOICE_REQUIRED


func open_choice() -> void:
	_k.call("UserMessagingPlatform").show_privacy_options_form(func(_e: Object) -> void: _start())


# --- the consent --------------------------------------------------------------------------------------------------------------

func _ump() -> Object:
	return _k.call("UserMessagingPlatform").consent_information


func _consent() -> void:
	var r: Object = _k.call("ConsentRequestParameters").new()
	r.tag_for_under_age_of_consent = FOR_CHILDREN
	_ump().update(r, _consent_known, func(_e: Object) -> void: _start())


func _consent_known() -> void:
	if int(_ump().get_consent_status()) == FORM_REQUIRED and _ump().get_is_consent_form_available():
		_k.call("UserMessagingPlatform").load_consent_form(_form, func(_e: Object) -> void: _start())
	else:
		_start()


func _form(form: Object) -> void:
	form.show(func(_e: Object) -> void: _start())


## After the consent, however it went: with leave (this time's or an earlier one's) the ads begin.
func _start() -> void:
	if not _ump().can_request_ads():
		_later()                       # (no net at the start of the app: the consent is asked for again)
		return
	_next = INF
	if _up:
		_load()
		return
	_up = true
	var l: Object = _k.call("OnInitializationCompleteListener").new()
	l.on_initialization_complete = func(_s: Object) -> void: _load()
	_k.call("MobileAds").initialize(l)


# --- the ad ---------------------------------------------------------------------------------------------------------------------

func _load() -> void:
	if _loading or _ad != null:
		return
	_loading = true
	_next = INF
	var c: Object = _k.call("RewardedAdLoadCallback").new()
	c.on_ad_loaded = func(ad: Object) -> void:
		_loading = false
		_tries = 0
		_ad = ad
		_ad_at = G.rt
	c.on_ad_failed_to_load = func(_e: Object) -> void:
		_loading = false
		_later()
	_k.call("RewardedAdLoader").new().load(unit(), _k.call("AdRequest").new(), c)


func _later() -> void:
	_next = G.rt + minf(RETRY * pow(2.0, float(_tries)), RETRY_MAX)
	_tries += 1


## The answer waits until the game is in front again: a hero who stood up behind the ad would stand on the pause page.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_front = false
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_front = true
			if _done.is_valid():
				_due = G.rt + BACK


func _process(_dt: float) -> void:
	if _front and (_closed_at < INF and (_earned or G.rt > _closed_at + LATE) or _done.is_valid() and G.rt > _due):
		_over(_earned)
	elif _next < INF and G.rt >= _next:
		_next = INF
		if _up:
			_load()
		else:
			_consent()
	elif _ad != null and not _done.is_valid() and G.rt > _ad_at + OLD:
		_drop()
		_load()


func _drop() -> void:
	if _ad != null:
		_ad.destroy()                  # (the plugin asks for this: an ad's memory is not Godot's)
	_ad = null


func _over(ok: bool) -> void:
	_nth += 1
	_closed_at = INF
	_drop()
	var done := _done
	_done = Callable()
	_load()
	if done.is_valid():
		done.call(ok)
