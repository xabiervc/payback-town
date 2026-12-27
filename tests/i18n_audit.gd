extends Node
## i18n audit for Payback Town.
## Run with: godot --headless --path . --quit --run-i18n-audit
## Exits 0 if the dictionaries are consistent, 1 otherwise.

var errors: Array = []

# Every key referenced by _t("...") calls in scripts/Main.gd
const CODE_KEYS := [
	"pets.title", "pets.hint",
	"settings.title", "settings.hint", "settings.language", "settings.sfx", "settings.music",
	"settings.village_name", "settings.reset",
	"tab.my_hollow", "tab.rivals", "tab.discoveries", "tab.progress", "tab.seasonal",
	"tab.prestige", "tab.achievements",
	"toast.welcome_gift",
	"daily.title", "toast.daily_login", "toast.freeze",
	"welcome.title", "welcome.body", "welcome.dismiss",
	"watch.ad", "hint.forage",
	"choose.rival",
	"checklist.title", "checklist.help",
	"seasonal.title", "seasonal.hint", "claim.seasonal", "seasonal.offline.title",
	"prestige.title", "prestige.hint",
	"achievements.title", "achievements.hint",
	"golden.btn",
	"toast.energy_granted", "toast.energy_denied",
	"toast.decoration_placed", "toast.decoration_locked", "toast.decoration_afford",
	"mission.finish", "toast.sync", "toast.seasonal_none", "toast.prestige_success",
	"prestige.reached.title", "prestige.reached.msg", "prestige.reached.btn",
	"acorns", "backend",
	"goal.demo_complete", "goal.visit_rivals", "goal.buy_decoration", "goal.first_merge",
	"energy", "combo", "board.full", "rating",
	"rival.label", "sneak.to",
	"incoming.pending", "incoming.none",
	"leaderboard.title", "marker.you",
	"history.title", "history.empty",
	"response.hit", "response.quiet",
	"forage", "harvest", "locked", "owned",
	"album.progress",
	"mission.claimed", "mission.claim",
	"collection",
	"no.seasonal", "seasonal.info", "claimed",
	"prestige.status", "prestige.btn_cost", "prestige.btn_need",
	"pets.active", "pets.adopt",
]

func _ready() -> void:
	var en := I18n.UI_EN.duplicate()
	var es := I18n.UI_ES.duplicate()

	# 1. Both directions with has() — every ES key exists in EN and vice versa
	for key in en.keys():
		if not es.has(key):
			errors.append("Missing ES key: %s" % key)
	for key in es.keys():
		if not en.has(key):
			errors.append("Missing EN key: %s" % key)

	# 2. No empty values in either dictionary
	for key in en.keys():
		if en[key] == "":
			errors.append("EN empty value for key: %s" % key)
	for key in es.keys():
		if es[key] == "":
			errors.append("ES empty value for key: %s" % key)

	# 3. Identical format placeholders (%s / %d / %.1f) in EN and ES
	for key in en.keys():
		if not es.has(key):
			continue
		var en_ph := _extract_placeholders(en[key])
		var es_ph := _extract_placeholders(es[key])
		if en_ph != es_ph:
			errors.append("Placeholder mismatch for '%s': EN=%s ES=%s" % [key, en_ph, es_ph])

	# 4. Every key used in code is defined
	var undefined: Array = []
	for key in CODE_KEYS:
		if not en.has(key):
			undefined.append(key)
	if undefined.size() > 0:
		var msg := "Keys used in code but not defined in i18n: "
		for k in undefined:
			msg += k + ", "
		errors.append(msg)

	# 5. Report unused keys (defined but never used in code)
	var unused: Array = []
	for key in en.keys():
		if not CODE_KEYS.has(key):
			unused.append(key)
	if unused.size() > 0:
		var msg := "i18n UNUSED keys (%d): " % unused.size()
		for k in unused:
			msg += k + ", "
		print(msg)

	# 6. Key counts
	print("i18n EN keys: %d, ES keys: %d" % [en.keys().size(), es.keys().size()])
	print("i18n code keys referenced: %d" % CODE_KEYS.size())

	if errors.is_empty():
		print("I18N_AUDIT_PASS")
		get_tree().quit(0)
	else:
		print("I18N_AUDIT_FAIL: %d error(s):" % errors.size())
		for e in errors:
			printerr("  - %s" % e)
		get_tree().quit(1)

## Extract printf-style placeholders (%s, %d, %.1f) from a format string.
func _extract_placeholders(text: String) -> Array:
	var out: Array = []
	var i := 0
	while i < text.length():
		if text[i] == "%":
			if i + 1 < text.length() and text[i + 1] == "%":
				i += 2  # escaped percent, skip
				continue
			if i + 1 < text.length():
				var c := text[i + 1]
				if c == "s" or c == "d":
					out.append(c)
					i += 2
					continue
				if c == "." and i + 3 < text.length() and text[i + 2] == "1" and text[i + 3] == "f":
					out.append("%.1f")
					i += 4
					continue
		i += 1
	return out
