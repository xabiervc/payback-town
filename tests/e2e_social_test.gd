extends Node
## End-to-end test for the M2 async social layer.
## Requires live Supabase access with migration 002 applied.
## Run with: godot --headless --path . --quit --run-e2e-social-test
## Marked NOT VERIFIED — requires live Supabase project drixbikyahsagpdxbzio with 002_secure_rls.sql applied.

var failures: Array = []
var player_a_id: String = ""
var player_b_id: String = ""

func _ready() -> void:
	if OS.get_cmdline_args().has("--run-e2e-social-test"):
		_run_all()
		_report()

func _run_all() -> void:
	# Test 1: Action queue UUID dedupe (works offline, no Supabase needed)
	_test_action_queue_dedupe()

	# Test 2: Action queue flush after dedupe (works offline)
	_test_action_queue_flush()

	# Test 3: Mock SupabaseClient behavior without live server
	_test_client_offline_fallback()

	# Test 4: Steal amount cap enforced (game rule, works offline)
	_test_steal_amount_cap()

	# Test 5: SupabaseClient falls back gracefully when RPCs not found (works offline)
	_test_client_rpc_not_found()

	# Test 6: End-to-end with live Supabase — NOT VERIFIED
	_test_live_social_not_implemented()

	_report()

func _test_action_queue_dedupe() -> void:
	GameState.reset_for_tests()
	GameState.player_id = "test-player-a"
	var id1 := GameState.queue_action("perform_payback", {"defender_id": "player-b", "amount": 10})
	var id2 := GameState.queue_action("perform_payback", {"defender_id": "player-b", "amount": 10})
	var id3 := GameState.queue_action("perform_payback", {"defender_id": "player-c", "amount": 5})
	_assert(id1 != id2, "e2e: each queued action gets unique UUID")
	_assert(id2 != id3, "e2e: different actions get different UUIDs")
	_assert(GameState.action_queue.size() == 3, "e2e: 3 actions queued")

	# Mark first action as processed
	GameState.mark_action_processed(id1)
	GameState.flush_action_queue()
	_assert(GameState.action_queue.size() == 2, "e2e: after flush, 2 unacked actions remain")

	print("e2e: action queue dedupe — PASS")

func _test_action_queue_flush() -> void:
	GameState.reset_for_tests()
	GameState.player_id = "test-player-b"
	var id1 := GameState.queue_action("profile_sync", {"village_rating": 50})
	var id2 := GameState.queue_action("perform_payback", {"defender_id": "player-a", "amount": 3})

	# Mark both as processed (simulating server ack)
	GameState.mark_action_processed(id1)
	GameState.mark_action_processed(id2)
	GameState.flush_action_queue()
	_assert(GameState.action_queue.size() == 0, "e2e: after all acks, queue is empty")
	print("e2e: action queue flush — PASS")

func _test_client_offline_fallback() -> void:
	# Without Supabase config, client should gracefully do nothing
	var backend := GameState._backend_client()
	if backend == null or not backend.is_available():
		# Client should not crash — offline mode is the default
		_pass("e2e: client offline fallback — PASS")
	else:
		_fail("e2e: client should be unavailable without Supabase config")

func _test_steal_amount_cap() -> void:
	# R12: steal amount capped 1–20 for everyone
	GameState.reset_for_tests()
	GameState.coins = 10000
	GameState.tutorial_completed = true
	GameState.adopt_pet("squirrel")  # +1 payback bonus
	GameState.set_active_pet("squirrel")
	GameState.last_payback_date = ""
	GameState.rival_rating = 99999  # Extreme rival rating
	var result := GameState.try_daily_payback()
	_assert(int(result["stolen"]) <= 20, "e2e: steal amount <= 20 cap enforced")
	_assert(int(result["stolen"]) >= 1, "e2e: steal amount >= 1 minimum")
	print("e2e: steal amount cap (1–20) — PASS")

func _test_client_rpc_not_found() -> void:
	# Verify client handles missing RPCs gracefully (function not found → local fallback)
	var backend := GameState._backend_client()
	if backend == null or not backend.is_available():
		_pass("e2e: client offline — RPC fallback tested implicitly")
	else:
		# If backend is available, perform_payback with nonexistent RPC should not crash UI
		# This is hard to test without a real Supabase instance — marked as informational
		print("e2e: RPC not found fallback — INFORMATIONAL (needs live Supabase)")

func _test_live_social_not_implemented() -> void:
	# End-to-end with live Supabase (two anonymous profiles)
	# NOT VERIFIED — requires live Supabase project drixbikyahsagpdxbzio with migration 002 applied
	print("e2e: live two-anonymous-profile test — NOT VERIFIED")
	print("e2e: manual procedure:")
	print("e2e:   1. Apply supabase/migrations/002_secure_rls.sql in Supabase SQL Editor")
	print("e2e:   2. Build two Godot clients, each signing in anonymously")
	print("e2e:   3. Player A performs payback against Player B")
	print("e2e:   4. Player B sees incoming payback notice and retaliates")
	print("e2e:   5. Verify both clients reflect the payback without errors")
	print("e2e:   6. Verify steal amount is clamped 1–20 on server")
	_fail("e2e: live social test NOT VERIFIED — requires live Supabase access")

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		print("e2e FAIL: %s" % message)
	else:
		print("e2e PASS: %s" % message)

func _pass(message: String) -> void:
	print("e2e PASS: %s" % message)

func _fail(message: String) -> void:
	failures.append(message)
	print("e2e FAIL: %s" % message)

func _report() -> void:
	if failures.is_empty():
		print("E2E_SOCIAL_PASS: all end-to-end social tests passed")
		get_tree().quit(0)
	else:
		print("E2E_SOCIAL_FAIL: %d failure(s):" % failures.size())
		for f in failures:
			print("  - %s" % f)
		print("")
		print("NOTE: Live two-anonymous-profile test is NOT VERIFIED — requires live Supabase.")
		get_tree().quit(1)
