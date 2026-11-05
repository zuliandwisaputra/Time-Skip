"""Original Phase C oscillator SFX only; leaves all Stage 10 assets intact.
Python standard library + ffmpeg; no samples or downloaded audio.
"""
import math
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

RATE = 22050
ROOT = Path(__file__).resolve().parents[1] / 'assets/audio/sfx'
for name, duration, low, high in [
    ('laserCharge', .65, 190, 1100), ('gateActivate', .24, 850, 180)
]:
    samples = []
    phase = 0
    for i in range(round(duration * RATE)):
        t = i / (duration * RATE)
        phase += 2 * math.pi * (low + (high - low) * t) / RATE
        envelope = math.sin(math.pi * t) ** 2
        samples.append(.16 * envelope * (math.sin(phase) + .2 * math.sin(phase * 3)))
    with tempfile.TemporaryDirectory() as temp:
        wav = Path(temp) / 'source.wav'
        with wave.open(str(wav), 'wb') as out:
            out.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
            out.writeframes(b''.join(struct.pack('<h', round(v * 32767)) for v in samples))
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(wav), '-c:a',
                        'libvorbis', '-q:a', '2', '-map_metadata', '-1',
                        str(ROOT / (name + '.ogg'))], check=True)
