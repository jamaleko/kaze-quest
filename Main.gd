extends Node2D

var player_pos := Vector2(160, 90)
var player_dir := Vector2.DOWN
var player_speed := 68.0
var player_hp := 5
var max_hp := 5
var invuln_timer := 0.0
var anim_time := 0.0
var is_moving := false

var attack_timer := 0.0
var attack_duration := 0.18

var room := Vector2(0, 0)
var has_key := false
var chest_opened := false
var door_unlocked := false
var boss_defeated := false
var quest_cleared := false
var msg_text := "Cari Kunci di Hutan Timur!"
var msg_timer := 4.0

var enemies := []
var walls := []
var chest_rect := Rect2()
var door_rect := Rect2()
var gem_pos := Vector2(-100, -100)
var heart_drop := Vector2(-100, -100)

var tex_grass: ImageTexture
var tex_wall: ImageTexture
var tex_player_idle: ImageTexture
var tex_player_walk: ImageTexture
var tex_slime: ImageTexture
var tex_heart_full: ImageTexture
var tex_heart_empty: ImageTexture
var tex_chest_closed: ImageTexture
var tex_chest_open: ImageTexture
var tex_key: ImageTexture
var tex_door: ImageTexture
var tex_gem: ImageTexture

var sfx_player: AudioStreamPlayer
var snd_slash: AudioStream
var snd_hit: AudioStream
var snd_kill: AudioStream
var snd_hurt: AudioStream

var dpad_touch_id := -1
var touch_dir := Vector2.ZERO
var btn_rects := {}
var ui_font: Font

func _ready():
	ui_font = Control.new().get_font("font")
	_generate_pixel_textures()
	_setup_audio()
	_setup_virtual_controls()
	_load_room(Vector2(0, 0))

func _setup_audio():
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	snd_slash = load("res://slash.wav")
	snd_hit = load("res://hit.wav")
	snd_kill = load("res://kill.wav")
	snd_hurt = load("res://hurt.wav")

func _play_sfx(stream: AudioStream):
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
	var pal_grass = {"G": Color("3b7d38"), "L": Color("4c9644"), "D": Color("2e662d"), "Y": Color("e8d358")}
	tex_grass = _make_tex([
		"GGGGGGGGGGGGGGGG", "GGLGGGGGGGGDGGGG", "GGGGGGGGGGGGGGGG", "GGGGGDGGGGGGGLGG",
		"GGGGGGGGGGGGGGGG", "GGYGGGGGGGGGGGGG", "GGGGGGGGGLGGGGGG", "GGGGGGGGGGGGGDGG",
		"GGGGGGGGGGGGGGGG", "GGGGGLGGGGGGGGGG", "GGGGGGGGGGGYGGGG", "GGDGGGGGGGGGGGGG",
		"GGGGGGGGGGGGGGGG", "GGGGGGGGDGGGGGGG", "GGGGLGGGGGGGGGLG", "GGGGGGGGGGGGGGGG"
	], pal_grass)

	var pal_wall = {"O": Color("3a281c"), "M": Color("7d593c"), "H": Color("a67c52"), "S": Color("593e29")}
	tex_wall = _make_tex([
		"HHHHHHHHHHHHHHHO", "HMMMMMMMMMMMMMSO", "HMMMMMMMMMMMMMSO", "HMMMMMMMMMMMMMSO",
		"HMMMMMMMMMMMMMSO", "HMMMMMMMMMMMMMSO", "HSSSSSSSSSSSSSSO", "OOOOOOOOOOOOOOHO",
		"HHHHHHHOHHHHHHHO", "HMMMMMSOHMMMMMMO", "HMMMMMSOHMMMMMMO", "HMMMMMSOHMMMMMMO",
		"HMMMMMSOHMMMMMMO", "HMMMMMSOHMMMMMMO", "HSSSSSSOHSSSSSSO", "OOOOOOOOOOOOOOOO"
	], pal_wall)

	var pal_hero = {"O": Color("1f1824"), "R": Color("e04868"), "D": Color("a82846"), "S": Color("ffcca8"), "B": Color("3273dc"), "C": Color("204d9c"), "Y": Color("f5c542"), "K": Color("5c3a21")}
	tex_player_idle = _make_tex([
		"....OOOOOO......", "...ORRRRRRO.....", "..ORRRRRRRRO....", "..ORDRRRRDRO....",
		"..ORSSSSSSRO....", "..ORSOSOSORO....", "..ORSSSSSSRO....", "...OOBBBBOO.....",
		"..OSBBBBBBCO....", "..OSBBBBBBCO....", "..OYYYYYYYYO....", "...OBBBBBBO.....",
		"...OBBOOBBO.....", "...OKKOOKKO.....", "....OO..OO......", "................"
	], pal_hero)
	tex_player_walk = _make_tex([
		"....OOOOOO......", "...ORRRRRRO.....", "..ORRRRRRRRO....", "..ORDRRRRDRO....",
		"..ORSSSSSSRO....", "..ORSOSOSORO....", "..ORSSSSSSRO....", "...OOBBBBOO.....",
		"..OSBBBBBBCO....", "..OSBBBBBBCO....", "..OYYYYYYYYO....", "...OBBBBBBO.....",
		"..OBBO..OBBO....", "..OKKO..OKKO....", "...OO....OO.....", "................"
	], pal_hero)

	var pal_slime = {"O": Color("183018"), "G": Color("52c445"), "L": Color("9ef075"), "D": Color("2d822b"), "W": Color("ffffff")}
	tex_slime = _make_tex([
		"................", "................", ".....OOOOOO.....", "...OOGGGGGGOO...",
		"..OGGLLGGGGGGO..", ".OGGLLGGGGGGGGO.", ".OGGGGGGGGGGGGO.", "OGGGOOGGGGOOGGGO",
		"OGGGWOGGGGWOGGGO", "OGGGGGGGGGGGGGGO", "OGGDDDDDDDDDDGGO", ".OODDDDDDDDDDOO.",
		"..OOOOOOOOOOOO..", "................", "................", "................"
	], pal_slime)

	var pal_heart = {"O": Color("24141c"), "R": Color("f02e48"), "L": Color("ff8596"), "E": Color("3b3640")}
	tex_heart_full = _make_tex([".OO..OO.", "ORROORRO", "ORLRRRRO", "ORRRRRRO", ".ORRRRO.", "..ORRO..", "...OO...", "........"], pal_heart)
	tex_heart_empty = _make_tex([".OO..OO.", "OEEOOEEO", "OEEEEEEO", "OEEEEEEO", ".OEEEEO.", "..OEEO..", "...OO...", "........"], pal_heart)

	var pal_chest = {"O": Color("241811"), "W": Color("9c5a28"), "L": Color("c97d3c"), "Y": Color("f5c542"), "D": Color("3b2314")}
	tex_chest_closed = _make_tex([
		"................", "..OOOOOOOOOOOO..", ".OLLLLLLLLLLLLLO", ".OLYYYYYYYYYYLO.",
		".OLLLLLYYLLLLLO.", ".OOOOOOYYOOOOOO.", ".OWWWWWYYWWWWWO.", ".OWWWWWWWWWWWWO.",
		".OWWWWWWWWWWWWO.", ".OWWWWWWWWWWWWO.", "..OOOOOOOOOOOO..", "................",
		"................", "................", "................", "................"
	], pal_chest)
	tex_chest_open = _make_tex([
		"..OOOOOOOOOOOO..", ".OLLLLLLLLLLLLLO", ".OOOOOOOOOOOOOO.", ".ODDDDDDDDDDDDO.",
		".ODDDDDDDDDDDDO.", ".OOOOOOYYOOOOOO.", ".OWWWWWYYWWWWWO.", ".OWWWWWWWWWWWWO.",
		".OWWWWWWWWWWWWO.", ".OWWWWWWWWWWWWO.", "..OOOOOOOOOOOO..", "................",
		"................", "................", "................", "................"
	], pal_chest)

	var pal_key = {"O": Color("2b1e08"), "Y": Color("ffd84d")}
	tex_key = _make_tex([
		"................", ".....OOOOOO.....", "....OYYYYYYO....", "....OYYOOYYO....",
		"....OYYYYYYO....", ".....OOYYOO.....", "......OYYO......", "......OYYOOO....",
		"......OYYYYO....", "......OYYOOO....", "......OYYYYO....", ".......OOOO.....",
		"................", "................", "................", "................"
	], pal_key)

	var pal_door = {"O": Color("1c1c24"), "S": Color("7a8299"), "L": Color("b0b8cc"), "Y": Color("f5c542")}
	tex_door = _make_tex([
		"OOOOOOOOOOOOOOOO", "OLLLLLLLLLLLLLLO", "OLSSOLLOOLLOOLLO", "OLSSOLLOOLLOOLLO",
		"OLSSOLLOOLLOOLLO", "OLSSOLLOOLLOOLLO", "OLSSOLLYYYYOOLLO", "OLSSOLLYYYYOOLLO",
		"OLSSOLLOOLLOOLLO", "OLSSOLLOOLLOOLLO", "OLSSOLLOOLLOOLLO", "OLSSOLLOOLLOOLLO",
		"OLSSOLLOOLLOOLLO", "OLLLLLLLLLLLLLLO", "OOOOOOOOOOOOOOOO", "OOOOOOOOOOOOOOOO"
	], pal_door)

	var pal_gem = {"O": Color("1a1429"), "C": Color("38d9ff"), "W": Color("ffffff"), "B": Color("1d85d1")}
	tex_gem = _make_tex([
		"................", ".....OOOOOO.....", "....OCWWWWCO....", "...OCWWCCCCCO...",
		"..OCCCCCCCCBBO..", "..OCCCCCCCCBBO..", "...OCCCCCCBBO...", "....OCCCCBBO....",
		".....OCCBBO.....", "......OBBO......", ".......OO.......", "................",
		"................", "................", "................", "................"
	], pal_gem)

func _show_msg(txt: String):
	msg_text = txt
	msg_timer = 3.5

func _load_room(r: Vector2):
	room = r
	walls.clear()
	enemies.clear()
	chest_rect = Rect2()
	door_rect = Rect2()
	gem_pos = Vector2(-100, -100)
	heart_drop = Vector2(-100, -100)

	if room.y == 0:
		walls.append(Rect2(0, 0, 320, 16))
	else:
		walls.append(Rect2(0, 0, 128, 16))
		walls.append(Rect2(192, 0, 128, 16))

	if room.y == 1:
		walls.append(Rect2(0, 164, 320, 16))
	else:
		walls.append(Rect2(0, 164, 128, 16))
		walls.append(Rect2(192, 164, 128, 16))

	if room.x == 0:
		walls.append(Rect2(0, 0, 16, 180))
	else:
		walls.append(Rect2(0, 0, 16, 64))
		walls.append(Rect2(0, 112, 16, 68))

	if room.x == 1:
		walls.append(Rect2(304, 0, 16, 180))
	else:
		walls.append(Rect2(304, 0, 16, 64))
		walls.append(Rect2(304, 112, 16, 68))

	if room == Vector2(0, 0):
		walls.append(Rect2(64, 48, 32, 32))
		walls.append(Rect2(208, 112, 32, 32))
		enemies.append({"pos": Vector2(120, 50), "hp": 2, "hit_timer": 0.0, "phase": 0.0, "boss": false})
		enemies.append({"pos": Vector2(240, 80), "hp": 2, "hit_timer": 0.0, "phase": 1.8, "boss": false})
	elif room == Vector2(1, 0):
		_show_msg("Hutan Timur: Tebas peti harta!")
		walls.append(Rect2(96, 48, 16, 80))
		chest_rect = Rect2(240, 80, 16, 16)
		enemies.append({"pos": Vector2(160, 44), "hp": 2, "hit_timer": 0.0, "phase": 0.5, "boss": false})
		enemies.append({"pos": Vector2(180, 130), "hp": 2, "hit_timer": 0.0, "phase": 2.1, "boss": false})
		enemies.append({"pos": Vector2(250, 44), "hp": 2, "hit_timer": 0.0, "phase": 3.2, "boss": false})
	elif room == Vector2(0, 1):
		_show_msg("Reruntuhan Selatan: Gerbang Bos")
		walls.append(Rect2(80, 64, 32, 32))
		if not door_unlocked:
			door_rect = Rect2(304, 64, 16, 48)
			walls.append(door_rect)
		if player_hp < max_hp:
			heart_drop = Vector2(52, 130)
		enemies.append({"pos": Vector2(160, 60), "hp": 2, "hit_timer": 0.0, "phase": 0.2, "boss": false})
		enemies.append({"pos": Vector2(220, 125), "hp": 2, "hit_timer": 0.0, "phase": 1.4, "boss": false})
	elif room == Vector2(1, 1):
		if not boss_defeated:
			_show_msg("AWAS! RAJA SLIME MUNCUL!")
			enemies.append({"pos": Vector2(210, 90), "hp": 7, "hit_timer": 0.0, "phase": 0.0, "boss": true})
		elif not quest_cleared:
			gem_pos = Vector2(210, 90)
func _setup_virtual_controls():
	btn_rects["UP"] = Rect2(32, 112, 22, 22)
	btn_rects["DOWN"] = Rect2(32, 152, 22, 22)
	btn_rects["LEFT"] = Rect2(10, 132, 22, 22)
	btn_rects["RIGHT"] = Rect2(54, 132, 22, 22)
	btn_rects["ATK"] = Rect2(272, 134, 32, 32)

func _input(event):
	if event is InputEventScreenTouch:
		var p = event.position
		if event.pressed:
			if btn_rects["ATK"].has_point(p):
				if attack_timer <= 0:
					_trigger_attack()
			elif _get_dpad_dir(p) != Vector2.ZERO:
				dpad_touch_id = event.index
				touch_dir = _get_dpad_dir(p)
		else:
			if event.index == dpad_touch_id:
				dpad_touch_id = -1
				touch_dir = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == dpad_touch_id:
			touch_dir = _get_dpad_dir(event.position)

func _get_dpad_dir(p: Vector2) -> Vector2:
	if btn_rects["UP"].has_point(p): return Vector2.UP
	if btn_rects["DOWN"].has_point(p): return Vector2.DOWN
	if btn_rects["LEFT"].has_point(p): return Vector2.LEFT
	if btn_rects["RIGHT"].has_point(p): return Vector2.RIGHT
	return Vector2.ZERO

func _trigger_attack():
	attack_timer = attack_duration
	var hit_any := false
	var killed_any := false
	var sword_box = _get_sword_rect()

	if chest_rect.size.x > 0 and not chest_opened and sword_box.intersects(chest_rect):
		chest_opened = true
		has_key = true
		hit_any = true
		_show_msg("Dapat KUNCI EMAS! Ke Selatan!")

	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		var rad := 13.0 if e["boss"] else 7.0
		var e_rect = Rect2(e["pos"] - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
		if sword_box.intersects(e_rect):
			hit_any = true
			e["hp"] -= 1
			e["hit_timer"] = 0.22
			var kb := 8.0 if e["boss"] else 16.0
			var knock_pos = e["pos"] + player_dir * kb
			if not _collides_wall(knock_pos):
				e["pos"] = knock_pos
			if e["hp"] <= 0:
				killed_any = true
				if e["boss"]:
					boss_defeated = true
					gem_pos = e["pos"]
					_show_msg("RAJA SLIME KALAH! Ambil Permata!")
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
	if msg_timer > 0:
		msg_timer -= delta

	var move = touch_dir
	if Input.is_action_pressed("ui_up"): move.y -= 1
	if Input.is_action_pressed("ui_down"): move.y += 1
	if Input.is_action_pressed("ui_left"): move.x -= 1
	if Input.is_action_pressed("ui_right"): move.x += 1
	if Input.is_action_just_pressed("ui_accept") and attack_timer <= 0:
		_trigger_attack()

	is_moving = move.length() > 0
	if is_moving:
		move = move.normalized()
		player_dir = move
		var next_pos = player_pos + move * player_speed * delta
		if not _collides_wall(next_pos):
			player_pos = next_pos

	if room == Vector2(0, 1) and not door_unlocked and has_key:
		if player_pos.distance_to(Vector2(296, 88)) < 20.0:
			door_unlocked = true
			_play_sfx(snd_kill)
			_show_msg("Gerbang Terbuka! Masuk ke Timur!")
			_load_room(room)

	if heart_drop.x > 0 and player_pos.distance_to(heart_drop) < 14.0:
		player_hp = min(max_hp, player_hp + 2)
		heart_drop = Vector2(-100, -100)
		_play_sfx(snd_hit)
		_show_msg("Nyawa Pulih +2 Hati!")

	if gem_pos.x > 0 and player_pos.distance_to(gem_pos) < 14.0:
		gem_pos = Vector2(-100, -100)
		quest_cleared = true
		player_hp = max_hp
		_play_sfx(snd_kill)
		_show_msg("MISI SELESAI! Permata Kaze Diraih!")

	if player_pos.x > 316 and room.x < 1:
		player_pos.x = 12
		_load_room(room + Vector2(1, 0))
	elif player_pos.x < 4 and room.x > 0:
		player_pos.x = 308
		_load_room(room - Vector2(1, 0))
	elif player_pos.y > 176 and room.y < 1:
		player_pos.y = 12
		_load_room(room + Vector2(0, 1))
	elif player_pos.y < 4 and room.y > 0:
		player_pos.y = 168
		_load_room(room - Vector2(0, 1))

	if attack_timer > 0: attack_timer -= delta
	if invuln_timer > 0: invuln_timer -= delta

	for e in enemies:
		e["phase"] += delta * 6.0
		if e["hit_timer"] > 0:
			e["hit_timer"] -= delta
			continue
		var spd := 32.0 if e["boss"] else 24.0
		var to_player = (player_pos - e["pos"]).normalized()
		var next_e = e["pos"] + to_player * spd * delta
		if not _collides_wall(next_e):
			e["pos"] = next_e

		var hit_dist := 17.0 if e["boss"] else 11.0
		if e["pos"].distance_to(player_pos) < hit_dist and invuln_timer <= 0:
			player_hp -= 1
			invuln_timer = 1.0
			_play_sfx(snd_hurt)
			if player_hp <= 0:
				player_hp = max_hp
				player_pos = Vector2(160, 90)
				_show_msg("Kamu tumbang! Bangkit di Awal...")
				_load_room(Vector2(0, 0))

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

	if door_rect.size.x > 0 and not door_unlocked:
		for dy in range(64, 112, 16):
			draw_texture(tex_door, Vector2(304, dy))

	if chest_rect.size.x > 0:
		var c_tex = tex_chest_open if chest_opened else tex_chest_closed
		draw_texture(c_tex, chest_rect.position)

	if heart_drop.x > 0:
		draw_texture(tex_heart_full, heart_drop - Vector2(4, 4))

	if gem_pos.x > 0:
		var float_y = sin(anim_time * 5.0) * 2.0
		draw_texture(tex_gem, gem_pos - Vector2(8, 8 + float_y))

	for e in enemies:
		var bounce = abs(sin(e["phase"])) * 2.5
		var mod = Color(1.0, 0.35, 0.35, 1.0) if e["hit_timer"] > 0 else Color(1, 1, 1, 1)
		if e["boss"]:
			draw_rect(Rect2(e["pos"] + Vector2(-11, 9), Vector2(22, 5)), Color(0, 0, 0, 0.4))
			draw_texture_rect(tex_slime, Rect2(e["pos"] - Vector2(16, 16 + bounce), Vector2(32, 32)), false, mod)
		else:
			draw_rect(Rect2(e["pos"] + Vector2(-5, 4), Vector2(10, 3)), Color(0, 0, 0, 0.35))
			draw_texture(tex_slime, e["pos"] - Vector2(8, 8 + bounce), mod)

	draw_rect(Rect2(player_pos + Vector2(-5, 5), Vector2(10, 3)), Color(0, 0, 0, 0.35))
	var p_mod = Color(1, 1, 1, 0.45) if invuln_timer > 0 else Color(1, 1, 1, 1)
	var cur_tex = tex_player_walk if (is_moving and int(anim_time * 10) % 2 == 1) else tex_player_idle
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

	if has_key:
		draw_texture(tex_key, Vector2(262, 1))
	if quest_cleared:
		draw_texture(tex_gem, Vector2(244, 1))

	for mx in range(2):
		for my in range(2):
			var m_col = Color(1.0, 0.9, 0.2) if room == Vector2(mx, my) else Color(0.2, 0.2, 0.2, 0.7)
			draw_rect(Rect2(284 + mx * 8, 4 + my * 6, 6, 4), m_col)

	if msg_timer > 0 or quest_cleared:
		draw_rect(Rect2(56, 18, 208, 14), Color(0.1, 0.08, 0.14, 0.8))
		draw_string(ui_font, Vector2(62, 28), msg_text, Color(1, 0.95, 0.75))

	for key in btn_rects:
		var r: Rect2 = btn_rects[key]
		if key == "ATK":
			draw_circle(r.get_center(), 15.0, Color(0.95, 0.72, 0.18, 0.45))
		else:
			draw_rect(r, Color(1, 1, 1, 0.25))
			draw_rect(r, Color(1, 1, 1, 0.5), false, 1.0)
