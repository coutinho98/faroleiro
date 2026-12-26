extends SceneTree
## Mede se sai som do jogo. Uso: godot --headless --path . -s testes/som.gd
func _initialize() -> void:
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.robo = true
	root.add_child(j)
	var pico := {"Master": -200.0, "Musica": -200.0, "Efeitos": -200.0, "Mar": -200.0}
	for i in 90:
		await create_timer(0.033).timeout
		if i == 45:
			j.sons.pancada.play()
			j.get_node("Morde").play()
		for b: String in pico:
			pico[b] = maxf(pico[b], AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(b), 0))
	print("PICO dB: ", pico)
	quit(0 if pico.Musica > -40.0 and pico.Master > -40.0 else 1)
