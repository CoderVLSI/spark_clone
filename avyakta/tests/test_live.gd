extends SceneTree
const Voice = preload("res://ai/live.gd")
var lines := []
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var v := Voice.new()
	root.add_child(v)
	var client := preload("res://ai/gemini.gd").new()
	root.add_child(client)
	client._limit = 0
	assert(v.start(client,{}).length()>0 and not v.active)
	var setup := v.setup_packet({"id":1,"life":2,"name":"Tara","mind":{"fear":.8}},Voice.MODEL)
	assert(setup.setup.model=="models/gemini-live-1")
	assert(setup.setup.generationConfig.responseModalities==["AUDIO"])
	assert("Tara" in setup.setup.systemInstruction.parts[0].text)
	assert(setup.setup.has("outputAudioTranscription") and setup.setup.has("inputAudioTranscription"))
	for rate in [16000,44100,48000]:
		var frames := PackedVector2Array()
		frames.resize(roundi(rate/25.))
		frames.fill(Vector2(.5,.5))
		var bytes := Voice.pcm(frames)
		assert(bytes.size()==1280 and bytes.decode_s16(0)==16384)
		frames.fill(Vector2(-1.,-1.))
		assert(Voice.pcm(frames).decode_s16(1278)==-32767)
	v.turn.connect(func(q,a): lines.append([q,a]))
	var packet := {"serverContent":{"modelTurn":{"parts":[{"inlineData":{"mimeType":"audio/pcm;rate=24000","data":"AQACAA=="}}]}}}
	v._parse(packet)
	assert(v._queue.is_empty())
	v.active = true
	v.listening = true
	v._parse(packet)
	assert(v._queue==PackedByteArray([1,0,2,0]))
	v._parse({"serverContent":{"interrupted":true}})
	assert(v._queue.is_empty())
	v._parse({"serverContent":{"inputTranscription":{"text":"Who are you?"},"outputTranscription":{"text":"I am "}}})
	v._parse({"serverContent":{"outputTranscription":{"text":"Tara."},"turnComplete":true}})
	assert(lines==[["Who are you?","I am Tara."]])
	v._parse({"error":{"code":403}})
	assert(not v.active and v._queue.is_empty())
	v.queue_free()
	client.queue_free()
	await process_frame
	print("PASS Live setup, privacy, 16 kHz capture conversion, 24 kHz audio queue, interruption, transcripts and failure")
	quit()
