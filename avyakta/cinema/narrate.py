"""Optional one-time ElevenLabs render. Only missing cues consume credits."""
import json
import os
import subprocess
import urllib.request
from pathlib import Path

folder = Path(__file__).resolve().parent
key = os.getenv("elevenlabs") or os.environ["ELEVENLABS_API_KEY"]
voice = os.getenv("AVYAKTA_VOICE_ID", "AfGQOwNTk8JotVVaad3o")
if not voice.isalnum():
    raise ValueError("Expected an ElevenLabs voice ID")
url = f"https://api.elevenlabs.io/v1/text-to-speech/{voice}?output_format=mp3_44100_128"
for i, cue in enumerate(json.loads((folder / "lines.json").read_text())):
    output = folder / f"line{i}.mp3"
    if output.exists():
        continue
    request = urllib.request.Request(url, headers={"xi-api-key": key, "Content-Type": "application/json","Accept":"audio/mpeg"},
        data=json.dumps({"text":cue["text"], "model_id":"eleven_v4"}).encode())
    with urllib.request.urlopen(request, timeout=60) as response:
        audio = response.read()
    check = subprocess.run(["ffprobe", "-v","error","-show_entries","stream=codec_name","-of","csv=p=0","pipe:0"],
                           input=audio, capture_output=True, check=True)
    if b'mp3' not in check.stdout:
        raise ValueError("Expected MP3 from ElevenLabs")
    output.write_bytes(audio)
    print(f"Rendered cue {i+1}", flush=True)
