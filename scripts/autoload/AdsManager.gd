extends Node
## Monetization rules for Payback Town, enforced here (Iron Rule R12):
## - Rewarded video ONLY. Zero interstitials anywhere in the game.
## - Always player-initiated: a button the player chooses to tap for a bonus,
##   never shown automatically, never blocking play.
## - Minimum gap between shows: players can't be hounded into back-to-back ads.
## - Daily cap on rewarded views to prevent ad fatigue.
## - Test ad IDs in debug builds; real ad unit IDs loaded from a config file
##   kept OUT of the repo.
##
## show_rewarded() interface is stable: on_complete is called with `true` only
## after a full rewarded view completes, `false` if denied or incomplete.
## Every caller in the UI stays unchanged when the AdMob SDK is wired up.

const MIN_SECONDS_BETWEEN_REWARDED := 20.0
## Maximum rewarded-video views per player per day.
const MAX_REWARDED_PER_DAY := 5

var _last_shown_unix: float = 0.0
var _shown_today: int = 0
var _last_day_checked: String = ""

## Ad unit IDs. Debug/test IDs are hardcoded for development. Release IDs
## are loaded from res://data/ads_config.json which is git-ignored and kept
## OUT of the repo. See docs/store/ads_config.example.json for the format.
var ad_unit_id_rewarded: String = "ca-app-pub-3940256099942544/5224354917"  # AdMob test ID

func _ready() -> void:
	_load_ad_config()

func _load_ad_config() -> void:
	var config_path := "res://data/ads_config.json"
	var f := FileAccess.open(config_path, FileAccess.READ)
	if not f:
		return  # Config file optional — test IDs used in debug builds
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("rewarded"):
		ad_unit_id_rewarded = parsed["rewarded"]

## Returns true when a rewarded ad may be shown (player-initiated, gap met,
## daily cap not exceeded). Callers should gate the "watch ad" button on this.
func can_show_rewarded() -> bool:
	var today := _today_string()
	if _last_day_checked != today:
		_last_day_checked = today
		_shown_today = 0
	if _shown_today >= MAX_REWARDED_PER_DAY:
		return false
	return Time.get_unix_time_from_system() - _last_shown_unix >= MIN_SECONDS_BETWEEN_REWARDED

## Returns today's date string for daily cap tracking.
func _today_string() -> String:
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()))

## on_complete is called with true only after a full, un-skippable rewarded view.
## The caller (UI button) is responsible for player-initiation.
func show_rewarded(on_complete: Callable) -> void:
	if not can_show_rewarded():
		on_complete.call(false)
		return
	_last_shown_unix = Time.get_unix_time_from_system()
	_shown_today += 1
	# M3 stub: real AdMob rewarded-ad call goes here via godot-admob-plugin.
	# The SDK's onRewarded callback should call on_complete.call(true)
	# only after a full, un-skippable view.
	on_complete.call(true)
