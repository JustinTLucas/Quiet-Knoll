extends SceneTree

# Executed by the Linux build runner, not on a visitor's phone.
func _initialize() -> void:
	var audio := preload("res://soundscape.gd").new()
	var bank := audio._render_bank()
	audio.free()
	var output := FileAccess.open("res://web_audio.bin",FileAccess.WRITE)
	if output==null or bank.is_empty():
		quit(1)
		return
	output.store_var(bank)
	output.close()
	quit()
