extends Node

@onready var bg_music_player: AudioStreamPlayer = $BackgroundMusicPlayer
@onready var sfx_player: AudioStreamPlayer = $SFXPlayer

# BG MUSIC :D
func play_bg_music(stream: AudioStream) -> void:
	if stream == null:
		return
		
	if bg_music_player.stream == stream and bg_music_player.playing:
		return
		
	bg_music_player.stream = stream
	bg_music_player.play()
	
func stop_bg() -> void:
	bg_music_player.stop()

#SFX
func play_sfx(stream: AudioStream, volume_db: float = 0.0) -> void:
	if stream == null:
		return
		
	var player : = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "SFX"
	player.volume_db = volume_db
	
	add_child(player)
	
	player.finished.connect(player.queue_free)
	player.play()
	
# Volume Settings
func set_bg_volume(value: float) -> void:
	var bus_index := AudioServer.get_bus_index("Background Music")
	if bus_index != -1:
		AudioServer.set_bus_volume_linear(bus_index, value)


func set_sfx_volume(value: float) -> void:
	var bus_index := AudioServer.get_bus_index("SFX")
	if bus_index != -1:
		AudioServer.set_bus_volume_linear(bus_index, value)
