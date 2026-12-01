extends SceneTree
## Ajuste estético «noche de juegos» (docs/ARTE.md): la lámpara de la mesa manda sobre la luz
## de la habitación, los personajes son más grandes sin agrandar sus rótulos, y reaccionan solos
## a los dados y a los turnos largos.

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# 1. Luz: la lámpara es la luz principal; la habitación queda en penumbra suave.
	var main: Node3D = (load("res://scenes/Main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	for i in 5:
		await process_frame
	var spot := main.find_child("TableWarmSpot", true, false) as SpotLight3D
	_check(spot != null and spot.light_energy > ToonStyle.MOOD_SUN * 3.0, "la lámpara de la mesa es la luz principal")
	_check(ToonStyle.MOOD_AMBIENT < 0.5 and ToonStyle.MOOD_SUN < 0.5, "la habitación queda en penumbra suave")
	var sun := main.find_child("*", true, false)
	for node in main.find_children("*", "DirectionalLight3D", true, false):
		sun = node
	if sun is DirectionalLight3D:
		_check(is_equal_approx((sun as DirectionalLight3D).light_energy, ToonStyle.MOOD_SUN), "el sol de la escena usa la luz de noche de juegos")
	main.queue_free()
	await process_frame

	# 2. Personajes más grandes con rótulos del mismo tamaño, y reacciones automáticas.
	var brisca: BriscaView = (load("res://scenes/Brisca.tscn") as PackedScene).instantiate() as BriscaView
	root.add_child(brisca)
	for i in 5:
		await process_frame
	var hud := brisca.get_node_or_null("TableHud") as TableHud
	var seats: TableSeats = hud.seats if hud != null else null
	_check(seats != null, "Brisca tiene asientos")
	if seats != null:
		var rival := seats.avatar(1)
		_check(rival.scale.is_equal_approx(Vector3.ONE * TableSeats.AVATAR_SCALE), "los personajes son más grandes")
		var label := rival.find_children("*", "Label3D", true, false).filter(func(n: Node) -> bool: return n.get_parent() == rival)
		_check(not label.is_empty() and (label[0] as Node3D).global_transform.basis.get_scale().is_equal_approx(Vector3.ONE), "sus rótulos conservan el tamaño")
		var overlay := brisca.find_child("SocialOverlay3D", true, false) as SocialOverlay3D
		_check(overlay != null, "la mesa tiene la capa social")
		if overlay != null:
			seats.set_active(0)
			overlay._last_reaction = -99.0
			overlay._on_die_result(6)
			_check(seats._emote_states[0] == "victory", "sacar un seis se celebra")
			await create_timer(0.6).timeout
			_check(seats._emote_states[1] == "shock", "y el rival se lleva las manos a la cabeza")
			overlay._last_reaction = -99.0
			seats._emote_states[1] = ""
			overlay._on_die_result(1)
			_check(seats._emote_states[1] == "laugh", "un uno le da risa al rival")
			seats._emote_states[1] = ""
			overlay._turn_seat = 0
			overlay._turn_started = overlay._clock - SocialOverlay3D.HURRY_AFTER - 1.0
			overlay._hurried = false
			overlay._react_to_turns()
			_check(seats._emote_states[1] == "hurry", "si el jugador tarda, el bot le mete prisa")
			seats._emote_states[1] = ""
			overlay._react_to_turns()
			_check(seats._emote_states[1] == "", "solo una vez por turno")
	brisca.queue_free()
	await process_frame

	if _failures > 0:
		push_error("art_mood: %d fallos" % _failures)
		quit(1)
	else:
		print("art_mood: OK")
		quit(0)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok  ", label)
	else:
		_failures += 1
		printerr("  FALLO  ", label)
