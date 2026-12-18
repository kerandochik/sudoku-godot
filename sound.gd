extends Node

const RATE = 22050
const MUSIC_TRACKS := [
	"res://music/01 BGM #01.mp3",
	"res://music/02 BGM #02.mp3",
	"res://music/03 BGM #03.mp3",
	"res://music/04 BGM #04.mp3",
]
const MUSIC_DB := -10.0

var samples := {}
var music: AudioStreamPlayer
var music_enabled := true
var music_volume := 0.8
var _music_index := -1
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	music = AudioStreamPlayer.new()
	music.name = "Music"
	music.finished.connect(_on_music_finished)
	add_child(music)

func play_cue(kind: String, volume := 1.0):
	if kind not in samples:
		var tones: Array = {
			"tap":[510], "pop":[610, 915], "error":[148, 105],
			"line":[523, 659, 784], "win":[523,659,784,1047,1319],
			"coin":[988, 1319], "toggle":[720, 960]
		}[kind if kind in ["tap","pop","error","line","win","coin","toggle"] else "tap"]
		var step: float = {"tap":0.0, "pop":0.065, "error":0.06, "line":0.025, "win":0.12, "coin":0.055, "toggle":0.04}[kind if kind in ["tap","pop","error","line","win","coin","toggle"] else "tap"]
		var duration := 0.045 if kind == "tap" else (0.44 if kind in ["win","line"] else 0.18)
		var frames := int(RATE * (duration + step * (tones.size() - 1)))
		var data := PackedByteArray()
		data.resize(frames * 2)
		for index in frames:
			var sample := 0.0
			for i in tones.size():
				var t := float(index) / RATE - i * step
				if t > 0 and t < duration:
					var env := minf(1, t * 240) * pow(1 - t/duration, 3)
					sample += sin(TAU * tones[i] * t) * env
			data.encode_s16(index * 2, int(sample * 4600))
		var stream := AudioStreamWAV.new()
		stream.mix_rate = RATE
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.data = data
		samples[kind] = stream
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = samples[kind]
	player.volume_db = linear_to_db(clampf(volume, 0.001, 1.0))
	player.finished.connect(player.queue_free)
	player.play()

func sync_music(enabled: bool, volume: float) -> void:
	music_enabled = enabled
	music_volume = clampf(volume, 0.0, 1.0)
	if music == null:
		return
	music.volume_db = linear_to_db(clampf(music_volume, 0.001, 1.0)) + MUSIC_DB
	if not music_enabled or music_volume <= 0.001:
		if music.playing:
			music.stream_paused = true
		return
	if music.playing:
		music.stream_paused = false
		return
	_play_next_music()

func _on_music_finished() -> void:
	if music_enabled and music_volume > 0.001:
		_play_next_music()

func _play_next_music() -> void:
	if MUSIC_TRACKS.is_empty():
		return
	var next := _rng.randi_range(0, MUSIC_TRACKS.size() - 1)
	if MUSIC_TRACKS.size() > 1:
		var guard := 0
		while next == _music_index and guard < 8:
			next = _rng.randi_range(0, MUSIC_TRACKS.size() - 1)
			guard += 1
	_music_index = next
	var stream = load(MUSIC_TRACKS[_music_index])
	if stream == null:
		return
	music.stream = stream
	music.volume_db = linear_to_db(clampf(music_volume, 0.001, 1.0)) + MUSIC_DB
	music.stream_paused = false
	music.play()
