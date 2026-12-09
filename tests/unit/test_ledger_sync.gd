extends TestCase

const NOW := 1_763_200_000
const PLAYERS_PATH := "/v1/players"
const TRANSACTIONS_PATH := "/v1/transactions"

var _transport: FakeHttpTransport
var _client: SyncApiClient
var _sync: LedgerSync
var _ledger: Ledger
var _synced: Dictionary


func before_each() -> void:
	_transport = FakeHttpTransport.new()
	_client = SyncApiClient.new(FakeHttpTransport.BASE_URL, _transport)
	_sync = LedgerSync.new(_client, 2)
	_ledger = Ledger.new()
	_synced = {}
	_ledger.apply("starter_grant", {"coins": 300}, "tutorial", NOW)
	_ledger.apply("focus:s1#1", {"coins": 25, "nature": 2, "xp": 25}, "focus", NOW + 10)
	_ledger.apply("buy:o_1", {"coins": -40}, "build", NOW + 20)


func after_each() -> void:
	_transport.free()


func test_first_push_signs_up_and_uploads_a_batch() -> void:
	_transport.responses = [_signup_ok("player-1", "token-1"), _accepted(2)]
	var result: Dictionary = await _sync.push(_ledger.entries(), _synced, NOW)
	assert_eq(result, {"ok": true, "sent": 2})
	assert_eq(_transport.paths(), [PLAYERS_PATH, TRANSACTIONS_PATH] as Array[String])
	assert_true(_transport.requests[1]["headers"].has("Authorization: Bearer token-1"))
	var rows: Array = _transport.requests[1]["body"]["transactions"]
	assert_false(rows[1].has("player_id"))
	assert_eq(rows[1]["idem_key"], "focus:s1#1")
	assert_eq(rows[1]["delta_coins"], 25)
	assert_eq(rows[1]["delta_nature"], 2)
	assert_eq(rows[1]["delta_xp"], 25)
	assert_eq(rows[1]["client_at"], Time.get_datetime_string_from_unix_time(NOW + 10) + "Z")
	assert_true(_synced.has("starter_grant") and _synced.has("focus:s1#1"))
	assert_false(_synced.has("buy:o_1"))


func test_failed_upload_is_retried_with_the_same_keys() -> void:
	_transport.responses = [_signup_ok("player-1", "token-1"), {"code": 503, "body": null}, _accepted(2)]
	var failed: Dictionary = await _sync.push(_ledger.entries(), _synced, NOW)
	assert_false(failed["ok"])
	assert_true(_synced.is_empty())
	await _sync.push(_ledger.entries(), _synced, NOW + 5)
	assert_eq(_transport.paths(), [PLAYERS_PATH, TRANSACTIONS_PATH, TRANSACTIONS_PATH] as Array[String])
	assert_eq(_keys(_transport.requests[2]["body"]), _keys(_transport.requests[1]["body"]))


func test_nothing_pending_sends_no_request() -> void:
	SyncBatch.mark_synced(_synced, _ledger.entries(), NOW)
	var result: Dictionary = await _sync.push(_ledger.entries(), _synced, NOW)
	assert_eq(result, {"ok": true, "sent": 0})
	assert_eq(_transport.requests.size(), 0)


func test_stored_session_is_reused() -> void:
	_client.session = {"player_id": "player-1", "token": "live"}
	_transport.responses = [_accepted(2)]
	await _sync.push(_ledger.entries(), _synced, NOW)
	assert_eq(_transport.paths(), [TRANSACTIONS_PATH] as Array[String])
	assert_true(_transport.requests[0]["headers"].has("Authorization: Bearer live"))


func test_rejected_token_clears_session_and_signs_up_again() -> void:
	_client.session = {"player_id": "player-1", "token": "revoked"}
	_transport.responses = [{"code": 401, "body": {"error": "unauthorized"}}, _signup_ok("player-2", "token-2"), _accepted(2)]
	var failed: Dictionary = await _sync.push(_ledger.entries(), _synced, NOW)
	assert_false(failed["ok"])
	assert_true(_client.session.is_empty())
	var retried: Dictionary = await _sync.push(_ledger.entries(), _synced, NOW + 5)
	assert_true(retried["ok"])
	assert_eq(_client.session["token"], "token-2")


func test_rejected_token_forgets_synced_keys_so_the_new_player_gets_the_full_log() -> void:
	_client.session = {"player_id": "player-1", "token": "revoked"}
	SyncBatch.mark_synced(_synced, _ledger.entries(), NOW)
	_ledger.apply("focus:s2#1", {"coins": 25}, "focus", NOW + 30)
	_transport.responses = [{"code": 401, "body": {"error": "unauthorized"}}, _signup_ok("player-2", "token-2"), _accepted(2)]
	var failed: Dictionary = await _sync.push(_ledger.entries(), _synced, NOW)
	assert_true(failed["reset"])
	assert_true(_synced.is_empty())
	await _sync.push(_ledger.entries(), _synced, NOW + 5)
	assert_eq(_keys(_transport.requests[2]["body"]), ["starter_grant", "focus:s1#1"])


func test_rejected_batch_is_skipped_so_later_entries_still_sync() -> void:
	_client.session = {"player_id": "player-1", "token": "live"}
	_transport.responses = [{"code": 400, "body": {"error": "invalid_body"}}, _accepted(1)]
	var rejected: Dictionary = await _sync.push(_ledger.entries(), _synced, NOW)
	assert_false(rejected["ok"])
	assert_eq(rejected["sent"], 2)
	await _sync.push(_ledger.entries(), _synced, NOW + 5)
	assert_eq(_keys(_transport.requests[1]["body"]), ["buy:o_1"])


func test_feedback_signs_up_then_posts_with_token() -> void:
	_transport.responses = [_signup_ok("player-1", "token-1"), {"code": 204, "body": null}]
	var feedback := {"category": "idea", "message": "More otters", "app_version": "0.1.0", "platform": "Web"}
	assert_true(await _client.send_feedback(feedback))
	assert_eq(_transport.paths(), [PLAYERS_PATH, "/v1/feedback"] as Array[String])
	assert_true(_transport.requests[1]["headers"].has("Authorization: Bearer token-1"))
	assert_eq(_transport.requests[1]["body"], feedback)


func test_feedback_with_rejected_token_clears_session() -> void:
	_client.session = {"player_id": "player-1", "token": "revoked"}
	_transport.responses = [{"code": 401, "body": {"error": "unauthorized"}}]
	assert_false(await _client.send_feedback({"category": "bug", "message": "x", "app_version": "0.1.0", "platform": "Web"}))
	assert_true(_client.session.is_empty())


func test_redeem_signs_up_and_returns_the_product() -> void:
	_transport.responses = [_signup_ok("player-1", "token-1"), {"code": 200, "body": {"product_id": "premium"}}]
	var result: Dictionary = await _client.redeem_code("  abcd-efgh-jkmn ")
	assert_eq(result, {"ok": true, "product_id": "premium"})
	assert_eq(_transport.paths(), [PLAYERS_PATH, "/v1/redeem"] as Array[String])
	assert_true(_transport.requests[1]["headers"].has("Authorization: Bearer token-1"))
	assert_eq(_transport.requests[1]["body"], {"code": "abcd-efgh-jkmn"})


func test_redeem_reports_server_errors_and_offline() -> void:
	_client.session = {"player_id": "player-1", "token": "live"}
	_transport.responses = [
		{"code": 404, "body": {"error": "invalid_code"}},
		{"code": 409, "body": {"error": "code_used"}},
		{"code": 400, "body": {"error": "invalid_body"}},
		{"code": 0, "body": null},
	]
	assert_eq(await _client.redeem_code("x"), {"ok": false, "error": "invalid_code"})
	assert_eq(await _client.redeem_code("x"), {"ok": false, "error": "code_used"})
	assert_eq(await _client.redeem_code("x"), {"ok": false, "error": "invalid_code"})
	assert_eq(await _client.redeem_code("x"), {"ok": false, "error": "offline"})


func test_revoked_products_lists_server_revocations() -> void:
	_client.session = {"player_id": "player-1", "token": "live"}
	_transport.responses = [{"code": 200, "body": {"revoked": ["premium"]}}, {"code": 0, "body": null}]
	assert_eq(await _client.revoked_products(), ["premium"])
	assert_eq(_transport.requests[0]["method"], HTTPClient.METHOD_GET)
	assert_true(_transport.requests[0]["headers"].has("Authorization: Bearer live"))
	assert_eq(await _client.revoked_products(), [])


func test_revoked_products_without_session_asks_nothing() -> void:
	assert_eq(await _client.revoked_products(), [])
	assert_true(_transport.requests.is_empty())


func test_signup_failure_uploads_nothing() -> void:
	_transport.responses = [{"code": 429, "body": {"error": "rate_limited"}}]
	var result: Dictionary = await _sync.push(_ledger.entries(), _synced, NOW)
	assert_false(result["ok"])
	assert_eq(_transport.requests.size(), 1)
	assert_true(_synced.is_empty())


func test_delete_player_sends_token_and_clears_session() -> void:
	_client.session = {"player_id": "player-1", "token": "live"}
	_transport.responses = [{"code": 204, "body": null}]
	assert_true(await _client.delete_player())
	assert_eq(_transport.requests[0]["method"], HTTPClient.METHOD_DELETE)
	assert_eq(_transport.paths(), [PLAYERS_PATH] as Array[String])
	assert_true(_transport.requests[0]["headers"].has("Authorization: Bearer live"))
	assert_true(_client.session.is_empty())


func test_delete_player_treats_unknown_token_as_already_deleted() -> void:
	_client.session = {"player_id": "player-1", "token": "revoked"}
	_transport.responses = [{"code": 401, "body": {"error": "unauthorized"}}]
	assert_true(await _client.delete_player())
	assert_true(_client.session.is_empty())


func test_delete_player_keeps_session_when_the_server_fails() -> void:
	_client.session = {"player_id": "player-1", "token": "live"}
	_transport.responses = [{"code": 503, "body": null}]
	assert_false(await _client.delete_player())
	assert_eq(_client.session["token"], "live")


func test_delete_player_without_session_sends_nothing() -> void:
	assert_true(await _client.delete_player())
	assert_eq(_transport.requests.size(), 0)


func test_prune_drops_keys_that_left_the_log() -> void:
	var synced := {"starter_grant": NOW, "gone": NOW}
	assert_eq(SyncBatch.prune(synced, _ledger.entries()), {"starter_grant": NOW})


func _signup_ok(player_id: String, token: String) -> Dictionary:
	return {"code": 201, "body": {"player_id": player_id, "token": token}}


func _accepted(count: int) -> Dictionary:
	return {"code": 200, "body": {"received": count, "accepted": count}}


func _keys(body: Dictionary) -> Array:
	return body["transactions"].map(func(row: Dictionary) -> String: return row["idem_key"])
