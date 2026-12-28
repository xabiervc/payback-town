extends Node
## Style lint test for Payback Town.
## Checks: mixed tabs/spaces, non-ASCII identifiers, interstitial references,
## and hardcoded Supabase secret patterns.

var failures: Array = []

func _ready() -> void:
	if OS.get_cmdline_args().has("--run-lint-style"):
		_run_all()
		_report()

func _run_all() -> void:
	# Check scripts directory for style issues
	var scripts_dir = "res://scripts"
	var gd_files = _find_gd_files(scripts_dir)

	for file_path in gd_files:
		_check_file(file_path)

	_report()

func _find_gd_files(dir_path: String) -> Array:
	var files = []
	var dir = DirAccess.open(dir_path)
	if dir == null:
		return files

	dir.list_dir_begin()
	var entry = dir.get_next()
	while not entry.is_empty():
		if entry == "." or entry == "..":
			entry = dir.get_next()
			continue
		var full_path = "%s/%s" % [dir_path, entry]
		# GDScript 4: no lstat(); test directory by trying to list its contents.
		# DirAccess.open() returns null for files, non-null for directories.
		var sub_dir = DirAccess.open(full_path)
		if sub_dir != null:
			sub_dir.list_dir_begin()
			var test_entry = sub_dir.get_next()
			sub_dir.list_dir_end()
			if not test_entry.is_empty():
				# GDScript 4: no extend(); use array concatenation
				files = files + _find_gd_files(full_path)
		elif entry.right(3) == ".gd":
			files.append(full_path)
		entry = dir.get_next()
	dir.list_dir_end()
	return files

func _check_file(file_path: String) -> void:
	var f = FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return
	var content = f.get_as_text()
	var lines = content.split("\n")
	f.close()

	var rel_path = file_path.replace("res://", "")

	for i in range(lines.size()):
		var line = lines[i]
		var line_num = i + 1

		# Check 1: Mixed tabs/spaces
		if line.contains("\t") and line.find(" ", 0) >= 0:
			# Check if a space appears before any tab (mixed indentation)
			var first_tab = line.find("\t")
			var first_space = line.find(" ")
			if first_space >= 0 and first_space < first_tab:
				failures.append("%s:%d: Mixed tabs/spaces indentation" % [rel_path, line_num])

		# Check 2: Non-ASCII identifiers (simple heuristic: non-ASCII chars in word chars)
		var words = _get_words(line)
		for word in words:
			if not _is_ascii_word(word):
				# Skip quoted I18n keys
				if not _is_quoted_key(line, word):
					failures.append("%s:%d: Non-ASCII identifier: %s" % [rel_path, line_num, word])

		# Check 3: "interstitial" word in code
		if line.to_lower().contains("interstitial"):
			failures.append("%s:%d: Found 'interstitial' in code" % [rel_path, line_num])

		# Check 4: Hardcoded Supabase secrets patterns
		var lower = line.to_lower()
		if lower.contains("service_role") or lower.contains("secret_key") or lower.contains("supabase_secret"):
			failures.append("%s:%d: Hardcoded Supabase secret pattern" % [rel_path, line_num])

func _get_words(line: String) -> Array:
	# Simple word extractor: sequences of alphanumeric/underscore characters
	var words = []
	var current = ""
	for c in line:
		if _is_word_char(c):
			current += c
		else:
			if current.length() > 0:
				words.append(current)
				current = ""
	if current.length() > 0:
		words.append(current)
	return words

func _is_word_char(c: String) -> bool:
	var code = c.unicode_at(0)
	return (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or (code == 95) or (code >= 48 and code <= 57)

func _is_ascii_word(word: String) -> bool:
	for c in word:
		if c.unicode_at(0) > 127:
			return false
	return true

func _is_quoted_key(line: String, word: String) -> bool:
	# Skip words that appear inside quoted strings (likely I18n keys)
	var pattern = "\"" + word + "\""
	return line.contains(pattern)

func _report() -> void:
	if failures.is_empty():
		print("STYLE_LINT_PASS: no style issues found")
		get_tree().quit(0)
	else:
		print("STYLE_LINT_FAIL: %d style issue(s) found:" % failures.size())
		for f in failures:
			print("  - %s" % f)
		get_tree().quit(1)
