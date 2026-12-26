extends SceneTree
# Fully offline. Even with real credentials set, no request can be dispatched.
class Fake:
	extends "res://ai/gemini.gd"
	var clock := 1000000
	var posts := []
	var enabled := true

	func _key() -> String:
		return "stub" if enabled else ""

	func _now() -> int:
		return clock

	func _send(payload: String) -> Error:
		posts.append(JSON.parse_string(payload))
		return OK

var received := []

func _initialize() -> void:
	_run.call_deferred()

func _reply(rows: Array) -> PackedByteArray:
	var candidate := {"finishReason": "STOP", "content": {"parts": [{"text": JSON.stringify(rows)}]}}
	return JSON.stringify({"candidates": [candidate]}).to_utf8_buffer()

func _run() -> void:
	var fake := Fake.new()
	root.add_child(fake)
	fake._ledger = "user://test_gemini_%d.json" % OS.get_process_id()
	fake._limit = 3
	fake.decisions.connect(func(items): received.append_array(items))
	var observations := []
	for id in 13:
		observations.append({"id": id, "life": 2})
	fake.enabled = false
	fake.consider(observations)
	assert(fake.posts.is_empty())
	fake.enabled = true
	fake.consider(observations)
	assert(fake.posts.size() == 1)
	var rows = JSON.parse_string(fake.posts[0].contents[0].parts[0].text)
	assert(rows.size() == 10)
	for item in rows:
		item.action = "explore"
		item.thought = "I see a tree."
	for invalid in ["oops", "{}", "[]", '{"candidates":[{"content":null}]}']:
		assert(fake._decode(invalid).is_empty())
	for edit in [{"id": 1}, {"id": 0.1}, {"life": 3}, {"thought": null}, {"action": "sleep"}]:
		var bad: Array = rows.duplicate(true)
		bad[0].merge(edit, true)
		assert(fake._decode(_reply(bad).get_string_from_utf8()).is_empty())
	fake._complete(0, 200, [], _reply(rows))
	assert(received.size() == 10 and received[0].id is int and received[0].life == 2)
	fake.clock += 59
	fake.consider(observations)
	assert(fake.posts.size() == 1)
	fake.clock += 1
	fake.consider(observations)
	assert(JSON.parse_string(fake.posts[1].contents[0].parts[0].text)[0].id == 10)
	fake._complete(0, 429, [], PackedByteArray())
	fake.clock += 299
	fake.consider(observations)
	assert(fake.posts.size() == 2)
	fake.clock += 1
	fake.consider(observations)
	assert(fake.posts.size() == 3)
	var restarted := Fake.new()
	root.add_child(restarted)
	restarted._ledger = fake._ledger
	restarted._limit = 3
	restarted.clock = fake.clock + 600
	restarted.consider(observations)
	assert(restarted.posts.is_empty())
	restarted.clock = 1000000 + 86400
	restarted.consider(observations)
	assert(restarted.posts.size() == 1)
	restarted._complete(0, 403, [], PackedByteArray())
	assert(restarted._limit == 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fake._ledger))
	print("Gemini offline tests passed")
	quit()
