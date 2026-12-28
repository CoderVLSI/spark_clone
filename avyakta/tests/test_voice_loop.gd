extends SceneTree
## The audio server mixes a synthetic tone. No microphone, API key or external
## server is used. The test exercises the production capture and output paths.
class Session:
	extends "res://ai/live.gd"
	func _capture_source() -> AudioStream:
		var sound := AudioStreamWAV.new()
		sound.mix_rate = 16000
		sound.format = AudioStreamWAV.FORMAT_16_BITS
		var samples := PackedByteArray()
		samples.resize(32000)
		for i in 16000: samples.encode_s16(i*2,roundi(15000*sin(TAU*i*330./16000.)))
		sound.data = samples
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sound.loop_end = 16000
		return sound

var turns := []
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var server := TCPServer.new()
	assert(server.listen(0,"127.0.0.1")==OK)
	var peer := WebSocketPeer.new()
	var voice := Session.new()
	root.add_child(voice)
	voice.turn.connect(func(q,a):turns.append([q,a]))
	var buses := AudioServer.bus_count
	voice._packet = voice.setup_packet({"name":"Nira"},voice.MODEL)
	voice._ws = WebSocketPeer.new()
	assert(voice._ws.connect_to_url("ws://127.0.0.1:%d"%server.get_local_port())==OK)
	voice._since = Time.get_ticks_msec()
	voice.active = true
	voice.set_process(true)
	var received := false
	var ready := false
	var connected := false
	while Time.get_ticks_msec()-voice._since<12000 and turns.is_empty():
		await process_frame
		if not connected and server.is_connection_available():
			assert(peer.accept_stream(server.take_connection())==OK)
			connected = true
		if not connected: continue
		peer.poll()
		while peer.get_available_packet_count()>0:
			var packet = JSON.parse_string(peer.get_packet().get_string_from_utf8())
			if not ready:
				assert(packet.has("setup") and not voice.listening)
				ready = true
				assert(peer.send_text('{"setupComplete":{}}')==OK)
			else:
				var data:PackedByteArray = Marshalls.base64_to_raw(packet.realtimeInput.audio.data)
				assert(data.size()==1280 and packet.realtimeInput.audio.mimeType=="audio/pcm;rate=16000")
				if received or data.count(0)==data.size(): continue
				received = true
				var part := {"inlineData":{"mimeType":"audio/pcm;rate=24000","data":Marshalls.raw_to_base64(data)}}
				var msg := {"serverContent":{"inputTranscription":{"text":"question"},"outputTranscription":{"text":"reply"},"modelTurn":{"parts":[part]},"turnComplete":true}}
				assert(peer.put_packet(JSON.stringify(msg).to_utf8_buffer())==OK)
	assert(ready and received and turns==[["question","reply"]])
	assert(voice._out.playing and voice._queue.is_empty() and voice.listening)
	assert(AudioServer.is_bus_mute(AudioServer.get_bus_index(voice._bus)))
	voice.stop()
	assert(AudioServer.bus_count==buses and not voice._mic.playing and not voice._out.playing)
	peer.close()
	server.stop()
	voice.queue_free()
	await create_timer(.4).timeout
	await process_frame
	print("PASS loopback WebSocket setup, muted capture bus, synthetic microphone, binary reply and speaker playback")
	quit()
