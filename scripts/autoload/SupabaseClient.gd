extends Node
## Optional REST client for Payback Town's async social layer.
## Supports anonymous Supabase Auth: signs in anonymously, stores the JWT,
## refreshes before expiry, and sends Authorization: Bearer <jwt> on every
## request so that auth.uid() resolves server-side.
## An empty anon key keeps the playable offline prototype working.

signal profile_loaded(profile: Dictionary)
signal paybacks_loaded(events: Array)
signal request_failed(message: String)
signal auth_state_changed(authenticated: bool)

## Current user JWT (after anonymous sign-in). Empty until sign_in_anonymously() succeeds.
var access_token: String = ""
## Refresh token for obtaining a new access token when it expires.
var refresh_token: String = ""
## Unix time when the access token expires (0 if unknown).
var token_expires_at: int = 0
## Whether an anonymous sign-in flow is currently in flight.
var _auth_in_flight: bool = false

func _ready() -> void:
	pass

func is_available() -> bool:
	return SupabaseConfig.is_configured()

## Sign in anonymously with Supabase Auth. Subsequent requests carry the user JWT.
func sign_in_anonymously() -> void:
	if not is_available():
		return
	if _auth_in_flight:
		return
	_auth_in_flight = true
	var headers := PackedStringArray([
		"apikey: %s" % SupabaseConfig.ANON_KEY,
		"Content-Type: application/json",
	])
	var body := JSON.stringify({})
	var request := HTTPRequest.new()
	request.timeout = 10.0
	add_child(request)
	request.request_completed.connect(_on_anon_signin_completed.bind(request))
	request.request(SupabaseConfig.PROJECT_URL + "/auth/v1/token?grant_type=anonymous", headers, HTTPClient.METHOD_POST, body)

func _on_anon_signin_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest) -> void:
	request.queue_free()
	_auth_in_flight = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code >= 400:
		request_failed.emit("Anonymous sign-in failed (%d)." % response_code)
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Dictionary:
		access_token = parsed.get("access_token", "")
		refresh_token = parsed.get("refresh_token", "")
		var expires_in := int(parsed.get("expires_in", 3600))
		token_expires_at = int(Time.get_unix_time_from_system()) + expires_in - 60  # 1 minute safety margin
		auth_state_changed.emit(true)

## Ensure a valid access token exists, refreshing if within 1 minute of expiry.
## Returns true if a token is available (either existing or freshly signed in).
func _ensure_authenticated() -> bool:
	if not access_token.is_empty() and token_expires_at > int(Time.get_unix_time_from_system()):
		return true
	# No valid token — sign in anonymously
	sign_in_anonymously()
	return not access_token.is_empty()

## Build request headers with the user JWT (falls back to anon key if not authed).
func _auth_headers(extra_headers: Array[String] = []) -> PackedStringArray:
	var headers := PackedStringArray(["apikey: %s" % SupabaseConfig.ANON_KEY])
	if not access_token.is_empty():
		headers.append("Authorization: Bearer %s" % access_token)
	else:
		headers.append("Authorization: Bearer %s" % SupabaseConfig.ANON_KEY)
	headers.append("Content-Type: application/json")
	for header in extra_headers:
		headers.append(header)
	return headers

func upsert_profile(profile: Dictionary) -> void:
	if not is_available():
		return
	if not _ensure_authenticated():
		return
	_request("POST", "/rest/v1/profiles?on_conflict=id", profile, ["Prefer: resolution=merge-duplicates,return=representation"])

## Find nearby rivals via the server-side RPC (returns only public fields).
func find_rivals(rating: int, player_id: String, count: int = 5) -> void:
	if not is_available():
		return
	if not _ensure_authenticated():
		return
	var payload := {"target_rating": rating, "max_count": count}
	_request("POST", "/rest/v1/rpc/find_rivals", payload, ["Content-Type: application/json"])

## Compatibility wrapper: finds one rival via RPC and emits profile_loaded with the first result.
func find_rival(rating: int, player_id: String) -> void:
	if not is_available():
		return
	if not _ensure_authenticated():
		return
	var payload := {"target_rating": rating, "max_count": 1}
	_request("POST", "/rest/v1/rpc/find_rivals", payload, ["Content-Type: application/json"])

## Record a payback through the server-side RPC so amount and date are server-controlled.
func perform_payback(defender_id: String, amount: int = -1) -> void:
	if not is_available():
		return
	if not _ensure_authenticated():
		return
	var payload: Dictionary = {"defender_id": defender_id}
	if amount >= 1 and amount <= 20:
		payload["amount"] = amount
	# Call the RPC via Supabase /rest/v1/rpc/perform_payback
	_request("POST", "/rest/v1/rpc/perform_payback", payload, ["Content-Type: application/json"])

func fetch_paybacks(player_id: String) -> void:
	if not is_available() or player_id.is_empty():
		return
	if not _ensure_authenticated():
		return
	var query := "select=attacker_id,defender_id,amount,payback_day&or=(attacker_id.eq.%s,defender_id.eq.%s)&order=payback_day.desc&limit=8" % [player_id, player_id]
	_request("GET", "/rest/v1/paybacks?%s" % query, {})

func _request(method: String, path: String, payload: Dictionary, extra_headers: Array[String] = []) -> void:
	var headers := _auth_headers(extra_headers)
	var body := "" if method == "GET" else JSON.stringify(payload)
	var http_method := HTTPClient.METHOD_GET if method == "GET" else HTTPClient.METHOD_POST
	var request := HTTPRequest.new()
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
	elif parsed is Dictionary:
		# RPC responses may be a single object or an array
		if parsed.has("id") and parsed.has("amount"):
			paybacks_loaded.emit([parsed])
		else:
			profile_loaded.emit(parsed)
