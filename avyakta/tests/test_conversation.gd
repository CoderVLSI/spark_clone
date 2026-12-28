extends SceneTree
## A fake transport exercises both request paths without external access.
class Fake:
	extends "res://ai/gemini.gd"
	var clock := 200000
	var posts := []
	var key_available := false
	var fail := false

	func _key() -> String:
		return "fixture" if key_available else ""

	func _now() -> int:
		return clock

	func _send(payload: String) -> Error:
		posts.append(JSON.parse_string(payload))
		return ERR_CANT_CONNECT if fail else OK

var replies := []
var plans := []

func _initialize() -> void:
	run.call_deferred()

func answer(text: String, reason := "STOP") -> PackedByteArray:
	var parts := [{"text":"Private reasoning", "thought":true}, {"text":text}]
	return JSON.stringify({"candidates":[{"finishReason":reason, "content":{"parts":parts}}]}).to_utf8_buffer()

func run() -> void:
	var client := Fake.new()
	root.add_child(client)
	client._limit = 5
	client._ledger = "user://test-chat-%d.json" % OS.get_process_id()
	client.reply.connect(func(text, error): replies.append([text, error]))
	client.decisions.connect(func(items): plans.append_array(items))
	var resident := {"name":"Amara", "life":2}
	var question := "Who are you?"
	var history := []
	for n in 4:
		history.append({"question":"Q%d" % n, "answer":"A%d" % n, "extra":"local only"})
	assert(client.chat_status() == "Gemini offline")
	assert(not client.converse(resident, [], question).is_empty())
	client.key_available = true
	assert(not client.converse(resident, [], "  ").is_empty())
	assert(not client.converse(resident, [], "A".repeat(501)).is_empty())
	assert(client.chat_status() == client.READY)
	for invalid in ["bad JSON", "[]", '{"candidates": [null]}', '{"candidates": [{"finishReason":"STOP","content":{"parts":false}}]}']:
		assert(client._answer(invalid).is_empty())
	assert(client.posts.is_empty() and not FileAccess.file_exists(client._ledger))
	# A resident's chat can begin even while a batch of actions is in flight.
	var observations := [{"id":1, "life":2}]
	client.consider(observations)
	assert(client.converse(resident, history, question).is_empty())
	assert(not client.converse(resident, [], question).is_empty())
	assert(client.posts.size() == 2)
	var data = JSON.parse_string(client.posts[1].contents[0].parts[0].text)
	assert(data.question == question and data.resident.name == "Amara")
	assert(data.earlier.size() == 3 and data.earlier[0] == {"question":"Q1","answer":"A1"})
	assert(not JSON.stringify(data).contains("local only"))
	client._http.request_completed.emit(0, 200, [], answer('[{"id":1,"life":2,"action":"rest","thought":"Rest."}]'))
	assert(plans.size() == 1 and replies.is_empty())
	client._chat.request_completed.emit(0, 200, [], answer("I am\nAmara."))
	assert(replies == [["I am Amara.", ""]])
	assert(client.converse(resident, [], question).is_empty())
	var stale := client._chat
	client.cancel_chat()
	assert(client.converse(resident, [], question).is_empty())
	stale.request_completed.emit(0, 200, [], answer("Late reply"))
	assert(replies.size() == 1)
	client._chat.request_completed.emit(0, 200, [], answer("x".repeat(1000)))
	assert(replies[1][0].length() == client.REPLY_LIMIT and replies[1][0].ends_with("…"))
	client.clock += 60
	client.consider(observations)
	assert(client.posts.size() == 4 and client.status.contains("chat only"))
	assert(client.converse(resident, [], question).is_empty())
	client._chat.request_completed.emit(0, 200, [], answer("Blocked content", "SAFETY"))
	assert(replies[2][0].is_empty() and not replies[2][1].is_empty())
	assert(client.converse(resident, [], question).contains("cap"))
	client.clock += client.DAY
	assert(client.converse(resident, [], question).is_empty())
	client._chat.request_completed.emit(0, 429, [], PackedByteArray())
	assert(replies[3][0].is_empty() and replies[3][1].contains("429"))
	client.clock += 299
	assert(client.converse(resident, [], question).contains("retry"))
	client.clock += 1
	client.fail = true
	assert(client.converse(resident, [], question).contains("Connection error"))
	assert(client._chat == null and replies.size() == 4)
	client.clock += client.DAY
	client.fail = false
	assert(client.converse(resident, [], question).is_empty())
	client._chat.request_completed.emit(0, 403, [], PackedByteArray())
	assert(client.chat_status().contains("403") and replies[4][0].is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(client._ledger))
	print("PASS resident chat, private thoughts, cancellation, concurrent plans, quotas and retry")
	quit()
