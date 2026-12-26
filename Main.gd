extends Node2D

# Status Pemain
var player_pos := Vector2(160, 90)
var player_dir := Vector2.DOWN
var player_speed := 65.0
var player_hp := 5
var max_hp := 5
var invuln_timer := 0.0
var anim_time := 0.0
var is_moving := false

# Status Pedang
var attack_timer := 0.0
var attack_duration := 0.18

# Data Musuh (Slime) & Dinding
var enemies := []
var walls := [
	Rect2(0, 0, 320, 16),      # Tembok Atas
	Rect2(0, 164, 320, 16),    # Tembok Bawah
	Rect2(0, 0, 16, 180),      # Tembok Kiri
	Rect2(304, 0, 16, 180),    # Tembok Kanan
	Rect2(80, 48, 32, 32),     # Pilar Batu 1
	Rect2(208, 100, 32, 32)    # Pilar Batu 2
]

# Tekstur Pixel Art Prosedural
var tex_grass: ImageTexture
var tex_wall: ImageTexture
var tex_player_idle: ImageTexture
var tex_player_walk: ImageTexture
var tex_slime: ImageTexture
var tex_heart_full: ImageTexture
var tex_heart_empty: ImageTexture

# Input Tombol Virtual
var touch_dir := Vector2.ZERO
var btn_rects := {}

func _ready():
	_generate_pixel_textures()
	_spawn_enemies()
	_setup_virtual_controls()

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
	# flags = 0 mematikan filter blur sehingga pixel art tetap tajam
	tex.create_from_image(img, 0)
	return tex

func _generate_pixel_textures():
	# 1. Tekstur Rumput 16x16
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

	# 2. Tekstur Tembok Batu 16x16
	var pal_wall = {
		"O": Color("3a281c"),
		"M": Color("7d593c"),
		"H": Color("a67c52"),
		"S": Color("593e29")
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
	pal_wall["I"] = Color("a67c52")
	tex_wall = _make_tex(grid_wall, pal_wall)

	# 3. Karakter Heroine (Bergaya Hazelnut Bastille: rambut pink/merah, baju biru)
	var pal_hero = {
		"O": Color("1f1824"), # Outline gelap
		"R": Color("e04868"), # Rambut merah muda cerah
		"D": Color("a82846"), # Bayangan rambut
		"S": Color("ffcca8"), # Kulit wajah/tangan
		"E": Color("1f1824"), # Mata
		"B": Color("3273dc"), # Tunik biru
		"C": Color("204d9c"), # Bayangan baju
		"Y": Color("f5c542"), # Sabuk emas
		"K": Color("5c3a21")  # Sepatu bot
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

	# 4. Musuh Slime Hijau 16x16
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

	# 5. Ikon Hati (HP) 8x8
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
	var sword_box = _get_sword_rect()
	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		var e_rect = Rect2(e["pos"] - Vector2(7, 7), Vector2(14, 14))
		if sword_box.intersects(e_rect):
			e["hp"] -= 1
			e["hit_timer"] = 0.2
			e["pos"] += player_dir * 16.0
			if e["hp"] <= 0:
				enemies.remove(i)

func _get_sword_rect() -> Rect2:
	var offset = player_dir * 13.0
	return Rect2(player_pos + offset - Vector2(8, 8), Vector2(16, 16))

func _process(delta):
	anim_time += delta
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
	# 1. Gambar Lantai Rumput Tile 16x16
	for y in range(0, 180, 16):
		for x in range(0, 320, 16):
			draw_texture(tex_grass, Vector2(x, y))

	# 2. Gambar Tembok & Pilar Batu Tile 16x16
	for w in walls:
		var wy = w.position.y
		while wy < w.position.y + w.size.y:
			var wx = w.position.x
			while wx < w.position.x + w.size.x:
				draw_texture(tex_wall, Vector2(wx, wy))
				wx += 16
			wy += 16

	# 3. Gambar Musuh Slime (dengan bayangan & animasi membal)
	for e in enemies:
		var bounce = abs(sin(e["phase"])) * 2.5
		draw_rect(Rect2(e["pos"] + Vector2(-5, 4), Vector2(10, 3)), Color(0, 0, 0, 0.35))
		var mod = Color(3, 3, 3) if e["hit_timer"] > 0 else Color(1, 1, 1)
		draw_texture(tex_slime, e["pos"] - Vector2(8, 8 + bounce), mod)

	# 4. Gambar Karakter Pemain (dengan bayangan & animasi langkah)
	draw_rect(Rect2(player_pos + Vector2(-5, 5), Vector2(10, 3)), Color(0, 0, 0, 0.35))
	var p_mod = Color(1, 1, 1, 0.45) if invuln_timer > 0 else Color(1, 1, 1)
	var cur_tex = tex_player_idle
	if is_moving and int(anim_time * 10) % 2 == 1:
		cur_tex = tex_player_walk
	draw_texture(cur_tex, player_pos - Vector2(8, 8), p_mod)

	# 5. Gambar Pedang & Efek Tebasan Sabit
	if attack_timer > 0:
		var s_center = player_pos + player_dir * 11.0
		var perp = Vector2(-player_dir.y, player_dir.x)
		# Efek ayunan cahaya biru-putih
		draw_line(s_center - perp * 9.0, s_center + perp * 9.0, Color(0.7, 0.95, 1.0, 0.85), 3.0)
		# Bilah pedang perak & gagang emas
		draw_line(player_pos + player_dir * 5.0, player_pos + player_dir * 16.0, Color(0.95, 0.95, 1.0), 2.5)
		draw_line(player_pos + player_dir * 6.0 - perp * 3.0, player_pos + player_dir * 6.0 + perp * 3.0, Color(0.95, 0.78, 0.2), 2.0)

	# 6. Gambar HUD Hati (Heart) di Kiri Atas
	for i in range(max_hp):
	var h_tex = tex_heart_full if i < player_hp else tex_heart_empty
	draw_texture(h_tex, Vector2(20 + i * 10, 4))
	# 7. Gambar Tombol Virtual D-Pad & Tombol Pedang
	for key in btn_rects:
	var r: Rect2 = btn_rects[key]
	if key == "ATK":
	draw_circle(r.get_center(), 15.0, Color(0.95, 0.72, 0.18, 0.45))
	draw_arc(r.get_center(), 15.0, 0, TAU, 24, Color(1, 0.9, 0.5, 0.7), 1.5)
	else:
	draw_rect(r, Color(1, 1, 1, 0.25))
	draw_rect(r, Color(1, 1, 1, 0.5), false, 1.0)
