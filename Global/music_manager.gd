extends Node

var forest_music: AudioStreamOggVorbis = preload("res://Audio/Music/Forest2-full.ogg")

## Seconds before the end of the track that the next playthrough starts.
const OVERLAP := 3.0
const VOLUME_DB := 0.0

var player := AudioStreamPlayer.new()

func _ready() -> void:
	forest_music.loop = false
	player.stream = forest_music
	player.volume_db = VOLUME_DB
	player.max_polyphony = 2
	add_child(player)

## Starts the music, or does nothing if it's already playing.
func play_music() -> void:
	if not player.playing:
		player.play()

func stop_music() -> void:
	player.stop()

func _process(_delta: float) -> void:
	if player.playing and player.get_playback_position() >= player.stream.get_length() - OVERLAP:
		player.play()
