extends Node
## Monetization rule for Payback Town, enforced here, not just in the design doc:
## - Rewarded video ONLY. There is no interstitial anywhere in this game.
## - Always player-initiated (a button the player chooses to tap for a bonus),
##   never shown automatically and never blocking play.
## - A minimum gap between shows so a player can't be hounded into watching back-to-back.
##
## M3 TODO: swap the body of show_rewarded() for a real AdMob rewarded-ad call
## (godot-admob-plugin). Keep the public interface (can_show_rewarded / show_rewarded)
## identical so every caller in the UI stays unchanged.

const MIN_SECONDS_BETWEEN_REWARDED := 20.0

var _last_shown_unix: float = 0.0


func can_show_rewarded() -> bool:
	return Time.get_unix_time_from_system() - _last_shown_unix >= MIN_SECONDS_BETWEEN_REWARDED


## on_complete is called with true only after a full, un-skippable rewarded view.
func show_rewarded(on_complete: Callable) -> void:
	if not can_show_rewarded():
		on_complete.call(false)
		return
	_last_shown_unix = Time.get_unix_time_from_system()
	# M0 stub: no ad SDK wired up yet, so the reward is granted immediately.
	on_complete.call(true)
