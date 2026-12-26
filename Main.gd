extends Node2D

var player_pos := Vector2(160, 90)
var player_dir := Vector2.DOWN
var player_speed := 65.0
var player_hp := 5
var max_hp := 5
var invuln_timer := 0.0
var anim_time := 0.0
var is_moving := false

var attack_timer := 0.0
var attack_duration := 0.18

var enemies := []
var walls := [
	Rect2(0, 0, 320, 16),
	Rect2(0, 164, 320, 16),
	Rect2(0, 0, 16, 180),
	Rect2(304, 0, 16, 180),
	Rect2(80, 48, 32, 32),
	Rect2(208, 100, 32, 32)
]

var tex_grass: ImageTexture
var tex_wall: ImageTexture
var tex_player_idle: ImageTexture
var tex_player_walk: ImageTexture
var tex_slime: ImageTexture
var tex_heart_full: ImageTexture
var tex_heart_empty: ImageTexture

var sfx_player: AudioStreamPlayer
var snd_slash: AudioStreamSample
var snd_hit: AudioStreamSample
var snd_kill: AudioStreamSample
var snd_hurt: AudioStreamSample

var touch_dir := Vector2.ZERO
var btn_rects := {}

func _ready():
	_generate_pixel_textures()
	_generate_retro_sounds()
	_spawn_enemies()
	_setup_virtual_controls()

func _make_sfx(duration: float, start_freq: float, end_freq: float, wave_type: int) -> AudioStreamSample:
	var sample_rate := 22050
	var num_samples := int(duration * sample_rate)
	var data := PoolByteArray()
	data.resize(num_samples * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	for i in range(num_samples):
		var t := float(i) / float(num_samples)
		var freq := lerp(start_freq, end_freq, t)
		phase += freq / float(sample_rate)
		var val := 0.0
		if wave_type == 0:
			val = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		else:
			var sq := 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
			val = lerp(rng.randf_range(-1.0, 1.0), sq, 0.35)

		var env := (1.0 - t) * 0.45
		var sample_int := int(clamp(val * env * 32767.0, -32768.0, 32767.0))
		data[i * 2] = sample_int & 0xFF
		data[i * 2 + 1] = (sample_int >> 8) & 0xFF

	var stream := AudioStreamSample.new()
	stream.format = AudioStreamSample.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _generate_retro_sounds():
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	snd_slash = _make_sfx(0.11, 950.0, 220.0, 1)
	snd_hit = _make_sfx(0.12, 320.0, 110.0, 0)
	snd_kill = _make_sfx(0.22, 420.0, 65.0, 1)
	snd_hurt = _make_sfx(0.24, 240.0, 80.0, 0)

func _play_sfx(stream: AudioStreamSample):
	if sfx_player and stream:
		sfx_player.stream = stream
		sfx_player.play()

func _make_tex(grid: Array, palette: Dictionary) -> ImageTexture:
	var h = grid.size()
	var w = grid[0].length()
	var img = Image.new()
	img.create(w, h, false, Image.FORMAT_RGBA8)
	img.lock()
	for y in range(h):
		var row: String = grid[y]
		for x in range(w):
			var ch = row[x]
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch])
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	img.unlock()
	var tex = ImageTexture.new()
	tex.create_from_image(img, 0)
	return tex

func _generate_pixel_textures():
	var pal_grass = {
		"G": Color("3b7d38"),
		"L": Color("4c9644"),
		"D": Color("2e662d"),
		"Y": Color("e8d358")
	}
	var grid_grass = [
		"GGGGGGGGGGGGGGGG",
		"GGLGGGGGGGGDGGGG",
		"GGGGGGGGGGGGGGGG",
		"GGGGGDGGGGGGGLGG",
		"GGGGGGGGGGGGGGGG",
		"GGYGGGGGGGGGGGGG",
		"GGGGGGGGGLGGGGGG",
		"GGGGGGGGGGGGGDGG",
		"GGGGGGGGGGGGGGGG",
		"GGGGGLGGGGGGGGGG",
		"GGGGGGGGGGGYGGGG",
		"GGDGGGGGGGGGGGGG",
		"GGGGGGGGGGGGGGGG",
		"GGGGGGGGDGGGGGGG",
		"GGGGLGGGGGGGGGLG",
		"GGGGGGGGGGGGGGGG"
	]
	tex_grass = _make_tex(grid_grass, pal_grass)

	var pal_wall = {
		"O": Color("3a281c"),
		"M": Color("7d593c"),
		"H": Color("a67c52"),
		"S": Color("593e29"),
		"I": Color("a67c52")
	}
	var grid_wall = [
		"HHHHHHHHHHHHHHHO",
		"HMMMMMMMMMMMMMSO",
		"HMMMMMMMMMMMMMSO",
		"HMMMMMMMMMMMMMSO",
		"HMMMMMMMMMMMMMSO",
		"HMMMMMMMMMMMMMSO",
		"HSSSSSSSSSSSSSSO",
		"OOOOOOOOOOOOOOHO",
		"HHHHHHHOHHHHHHHO",
		"HMMMMMSOIMMMMMMO",
		"HMMMMMSOHMMMMMMO",
		"HMMMMMSOHMMMMMMO",
		"HMMMMMSOHMMMMMMO",
		"HMMMMMSOHMMMMMMO",
		"HSSSSSSOHSSSSSSO",
		"OOOOOOOOOOOOOOOO"
	]
	tex_wall = _make_tex(grid_wall, pal_wall)
	var pal_hero = {
		"O": Color("1f1824"),
		"R": Color("e04868"),
		"D": Color("a82846"),
		"S": Color("ffcca8"),
		"E": Color("1f1824"),
		"B": Color("3273dc"),
		"C": Color("204d9c"),
		"Y": Color("f5c542"),
		"K": Color("5c3a21")
	}
	var grid_hero_idle = [
		"....OOOOOO......",
		"...ORRRRRRO.....",
		"..ORRRRRRRRO....",
		"..ORDRRRRDRO....",
		"..ORSSSSSSRO....",
		"..ORSESESERO....",
		"..ORSSSSSSRO....",
		"...OOBBBBOO.....",
		"..OSBBBBBBCO....",
		"..OSBBBBBBCO....",
		"..OYYYYYYYYO....",
		"...OBBBBBBO.....",
		"...OBBOOBBO.....",
		"...OKKOOKKO.....",
		"....OO..OO......",
		"................"
	]
	var grid_hero_walk = [
		"....OOOOOO......",
		"...ORRRRRRO.....",
		"..ORRRRRRRRO....",
		"..ORDRRRRDRO....",
		"..ORSSSSSSRO....",
		"..ORSESESERO....",
		"..ORSSSSSSRO....",
		"...OOBBBBOO.....",
		"..OSBBBBBBCO....",
		"..OSBBBBBBCO....",
		"..OYYYYYYYYO....",
		"...OBBBBBBO.....",
		"..OBBO..OBBO....",
		"..OKKO..OKKO....",
		"...OO....OO.....",
		"................"
	]
	tex_player_idle = _make_tex(grid_hero_idle, pal_hero)
	tex_player_walk = _make_tex(grid_hero_walk, pal_hero)

	var pal_slime = {
		"O": Color("183018"),
		"G": Color("52c445"),
		"L": Color("9ef075"),
		"D": Color("2d822b"),
		"W": Color("ffffff")
	}
	var grid_slime = [
		"................",
		"................",
		".....OOOOOO.....",
		"...OOGGGGGGOO...",
		"..OGGLLGGGGGGO..",
		".OGGLLGGGGGGGGO.",
		".OGGGGGGGGGGGGO.",
		"OGGGOOGGGGOOGGGO",
		"OGGGWOGGGGWOGGGO",
		"OGGGGGGGGGGGGGGO",
		"OGGDDDDDDDDDDGGO",
		".OODDDDDDDDDDOO.",
		"..OOOOOOOOOOOO..",
		"................",
		"................",
		"................"
	]
	tex_slime = _make_tex(grid_slime, pal_slime)

	var pal_heart = {
		"O": Color("24141c"),
		"R": Color("f02e48"),
		"L": Color("ff8596"),
		"E": Color("3b3640")
	}
	var grid_heart_full = [
		".OO..OO.",
		"ORROORRO",
		"ORLRRRRO",
		"ORRRRRRO",
		".ORRRRO.",
		"..ORRO..",
		"...OO...",
		"........"
	]
	var grid_heart_empty = [
		".OO..OO.",
		"OEEOOEEO",
		"OEEEEEEO",
		"OEEEEEEO",
		".OEEEEO.",
		"..OEEO..",
		"...OO...",
		"........"
	]
	tex_heart_full = _make_tex(grid_heart_full, pal_heart)
	tex_heart_empty = _make_tex(grid_heart_empty, pal_heart)

func _spawn_enemies():
	enemies.clear()
	enemies.append({"pos": Vector2(60, 40), "hp": 2, "hit_timer": 0.0, "phase": 0.0})
	enemies.append({"pos": Vector2(260, 50), "hp": 2, "hit_timer": 0.0, "phase": 1.5})
	enemies.append({"pos": Vector2(240, 140), "hp": 2, "hit_timer": 0.0, "phase": 3.0})

func _setup_virtual_controls():
	btn_rects["UP"] = Rect2(32, 112, 22, 22)
	btn_rects["DOWN"] = Rect2(32, 152, 22, 22)
	btn_rects["LEFT"] = Rect2(10, 132, 22, 22)
	btn_rects["RIGHT"] = Rect2(54, 132, 22, 22)
	btn_rects["ATK"] = Rect2(272, 134, 32, 32)

func _input(event):
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_update_touch(event)

func _update_touch(event):
	if event is InputEventScreenTouch and not event.pressed:
		touch_dir = Vector2.ZERO
		return

	var p = event.position
	touch_dir = Vector2.ZERO
	if btn_rects["UP"].has_point(p):
		touch_dir.y = -1
	elif btn_rects["DOWN"].has_point(p):
		touch_dir.y = 1
	elif btn_rects["LEFT"].has_point(p):
		touch_dir.x = -1
	elif btn_rects["RIGHT"].has_point(p):
		touch_dir.x = 1

	if event is InputEventScreenTouch and event.pressed:
		if btn_rects["ATK"].has_point(p) and attack_timer <= 0:
			_trigger_attack()

func _trigger_attack():
	attack_timer = attack_duration
	var hit_any := false
	var killed_any := false
	var sword_box = _get_sword_rect()
	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		var e_rect = Rect2(e["pos"] - Vector2(7, 7), Vector2(14, 14))
		if sword_box.intersects(e_rect):
			hit_any = true
			e["hp"] -= 1
			e["hit_timer"] = 0.2
			var knock_pos = e["pos"] + player_dir * 16.0
			if not _collides_wall(knock_pos):
				e["pos"] = knock_pos
			if e["hp"] <= 0:
				killed_any = true
				enemies.remove(i)

	if killed_any:
		_play_sfx(snd_kill)
	elif hit_any:
		_play_sfx(snd_hit)
	else:
		_play_sfx(snd_slash)

func _get_sword_rect() -> Rect2:
	var offset = player_dir * 13.0
	return Rect2(player_pos + offset - Vector2(8, 8), Vector2(16, 16))

func _process(delta):
	anim_time += delta
	var move = touch_dir
	if Input.is_action_pressed("ui_up"):
		move.y -= 1
	if Input.is_action_pressed("ui_down"):
		move.y += 1
	if Input.is_action_pressed("ui_left"):
		move.x -= 1
	if Input.is_action_pressed("ui_right"):
		move.x += 1
	if Input.is_action_just_pressed("ui_accept") and attack_timer <= 0:
		_trigger_attack()

	is_moving = move.length() > 0
	if is_moving:
		move = move.normalized()
		player_dir = move
		var next_pos = player_pos + move * player_speed * delta
		if not _collides_wall(next_pos):
			player_pos = next_pos

	if attack_timer > 0:
		attack_timer -= delta
	if invuln_timer > 0:
		invuln_timer -= delta

	for e in enemies:
		e["phase"] += delta * 6.0
		if e["hit_timer"] > 0:
			e["hit_timer"] -= delta
			continue
		var to_player = (player_pos - e["pos"]).normalized()
		var next_e = e["pos"] + to_player * 24.0 * delta
		if not _collides_wall(next_e):
			e["pos"] = next_e

		if e["pos"].distance_to(player_pos) < 11.0 and invuln_timer <= 0:
			player_hp -= 1
			invuln_timer = 1.0
			_play_sfx(snd_hurt)
			if player_hp <= 0:
				player_hp = max_hp
				player_pos = Vector2(160, 90)
				_spawn_enemies()

	update()

func _collides_wall(pos: Vector2) -> bool:
	var p_rect = Rect2(pos - Vector2(5, 5), Vector2(10, 10))
	for w in walls:
		if p_rect.intersects(w):
			return true
	return false

func _draw():
	for y in range(0, 180, 16):
		for x in range(0, 320, 16):
			draw_texture(tex_grass, Vector2(x, y))

	for w in walls:
		var wy = w.position.y
		while wy < w.position.y + w.size.y:
			var wx = w.position.x
			while wx < w.position.x + w.size.x:
				draw_texture(tex_wall, Vector2(wx, wy))
				wx += 16
			wy += 16

	for e in enemies:
		var bounce = abs(sin(e["phase"])) * 2.5
		draw_rect(Rect2(e["pos"] + Vector2(-5, 4), Vector2(10, 3)), Color(0, 0, 0, 0.35))
		var mod = Color(3, 3, 3) if e["hit_timer"] > 0 else Color(1, 1, 1)
		draw_texture(tex_slime, e["pos"] - Vector2(8, 8 + bounce), mod)

	draw_rect(Rect2(player_pos + Vector2(-5, 5), Vector2(10, 3)), Color(0, 0, 0, 0.35))
	var p_mod = Color(1, 1, 1, 0.45) if invuln_timer > 0 else Color(1, 1, 1)
	var cur_tex = tex_player_idle
	if is_moving and int(anim_time * 10) % 2 == 1:
		cur_tex = tex_player_walk
	draw_texture(cur_tex, player_pos - Vector2(8, 8), p_mod)

	if attack_timer > 0:
		var s_center = player_pos + player_dir * 11.0
		var perp = Vector2(-player_dir.y, player_dir.x)
		draw_line(s_center - perp * 9.0, s_center + perp * 9.0, Color(0.7, 0.95, 1.0, 0.85), 3.0)
		draw_line(player_pos + player_dir * 5.0, player_pos + player_dir * 16.0, Color(0.95, 0.95, 1.0), 2.5)
		draw_line(player_pos + player_dir * 6.0 - perp * 3.0, player_pos + player_dir * 6.0 + perp * 3.0, Color(0.95, 0.78, 0.2), 2.0)

	for i in range(max_hp):
		var h_tex = tex_heart_full if i < player_hp else tex_heart_empty
		draw_texture(h_tex, Vector2(20 + i * 10, 4))

	for key in btn_rects:
		var r: Rect2 = btn_rects[key]
		if key == "ATK":
			draw_circle(r.get_center(), 15.0, Color(0.95, 0.72, 0.18, 0.45))
			draw_arc(r.get_center(), 15.0, 0, TAU, 24, Color(1, 0.9, 0.5, 0.7), 1.5)
		else:
			draw_rect(r, Color(1, 1, 1, 0.25))
			draw_rect(r, Color(1, 1, 1, 0.5), false, 1.0)
