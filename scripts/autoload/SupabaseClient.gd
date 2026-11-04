extends Node
## Optional REST client for Payback Town's async social layer.
## An empty anon key keeps the playable offline prototype working.

signal profile_loaded(profile: Dictionary)
signal paybacks_loaded(events: Array)
signal request_failed(message: String)

func _ready() -> void:
	pass

func is_available() -> bool:
	return SupabaseConfig.is_configured()

func upsert_profile(profile: Dictionary) -> void:
	if not is_available():
		return
	_request("POST", "/rest/v1/profiles?on_conflict=id", profile, ["Prefer: resolution=merge-duplicates,return=representation"])

func find_rival(rating: int, player_id: String) -> void:
	if not is_available():
		return
	var query := "select=*&village_rating=gte.%d&village_rating=lte.%d&id=neq.%s&limit=1" % [rating - 15, rating + 15, player_id]
	_request("GET", "/rest/v1/profiles?%s" % query, {})

func create_payback(attacker_id: String, defender_id: String, amount: int) -> void:
	if not is_available():
		return
	_request("POST", "/rest/v1/paybacks", {"attacker_id": attacker_id, "defender_id": defender_id, "amount": amount}, [])

func fetch_paybacks(player_id: String) -> void:
	if not is_available() or player_id.is_empty():
		return
	var query := "select=attacker_id,defender_id,amount,payback_day&or=(attacker_id.eq.%s,defender_id.eq.%s)&order=payback_day.desc&limit=8" % [player_id, player_id]
	_request("GET", "/rest/v1/paybacks?%s" % query, {})

func _request(method: String, path: String, payload: Dictionary, extra_headers: Array[String] = []) -> void:
	var headers := PackedStringArray(["apikey: %s" % SupabaseConfig.ANON_KEY, "Authorization: Bearer %s" % SupabaseConfig.ANON_KEY, "Content-Type: application/json"])
	for header in extra_headers:
		headers.append(header)
	var body := "" if method == "GET" else JSON.stringify(payload)
	var http_method := HTTPClient.METHOD_GET if method == "GET" else HTTPClient.METHOD_POST
	var request := HTTPRequest.new()
	# Without a timeout, a dropped connection (airplane mode, flaky Wi-Fi) leaves the
	# request hanging forever: no signal fires, the node is never freed, and the UI
	# never learns to fall back to local/offline data.
	request.timeout = 10.0
	add_child(request)
	request.request_completed.connect(_on_request_completed.bind(request))
	request.request(SupabaseConfig.PROJECT_URL + path, headers, http_method, body)

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest) -> void:
	request.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or response_code >= 400:
		request_failed.emit("Supabase request failed (%d)." % response_code)
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Array and not parsed.is_empty() and parsed[0] is Dictionary:
		if parsed[0].has("attacker_id") and parsed[0].has("payback_day"):
			paybacks_loaded.emit(parsed)
		else:
			profile_loaded.emit(parsed[0])
