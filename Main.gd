extends Node2D

var player_pos := Vector2(160, 96)
var player_dir := Vector2.DOWN
var player_speed := 68.0
var player_hp := 5
var max_hp := 5
var sword_dmg := 1
var invuln_timer := 0.0
var anim_time := 0.0
var is_moving := false
var attack_timer := 0.0

var room := Vector2(0, 0)
var has_bow := false
var arrows_count := 0
var has_key := false
var door_unlocked := false
var opened_chests := {}
var boss_defeated := false
var quest_cleared := false
var msg_text := "Bicara pada Tetua Desa di atas!"
var msg_timer := 4.5

var enemies := []
var projectiles := []
var walls := []
var chest_rect := Rect2()
var chest_id := ""
var chest_reward := ""
var door_rect := Rect2()
var npc_pos := Vector2(-100, -100)
var npc_msg := ""
var gem_pos := Vector2(-100, -100)
var heart_drop := Vector2(-100, -100)

var tex_floor: Array = []
var tex_wall: Array = []
var tex_player_idle: ImageTexture
var tex_player_walk: ImageTexture
var tex_npc: ImageTexture
var tex_slime: ImageTexture
var tex_bat: ImageTexture
var tex_scorp: ImageTexture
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
			img.set_pixel(x, y, palette[ch] if palette.has(ch) else Color(0, 0, 0, 0))
	img.unlock()
	var tex = ImageTexture.new()
	tex.create_from_image(img, 0)
	return tex
func _generate_pixel_textures():
	var g_grid = [
		"GGGGGGGGGGGGGGGG", "GGLGGGGGGGGDGGGG", "GGGGGGGGGGGGGGGG", "GGGGGDGGGGGGGLGG",
		"GGGGGGGGGGGGGGGG", "GGYGGGGGGGGGGGGG", "GGGGGGGGGLGGGGGG", "GGGGGGGGGGGGGDGG",
		"GGGGGGGGGGGGGGGG", "GGGGGLGGGGGGGGGG", "GGGGGGGGGGGYGGGG", "GGDGGGGGGGGGGGGG",
		"GGGGGGGGGGGGGGGG", "GGGGGGGGDGGGGGGG", "GGGGLGGGGGGGGGLG", "GGGGGGGGGGGGGGGG"
	]
	var w_grid = [
		"HHHHHHHHHHHHHHHO", "HMMMMMMMMMMMMMSO", "HMMMMMMMMMMMMMSO", "HMMMMMMMMMMMMMSO",
		"HMMMMMMMMMMMMMSO", "HMMMMMMMMMMMMMSO", "HSSSSSSSSSSSSSSO", "OOOOOOOOOOOOOOHO",
		"HHHHHHHOHHHHHHHO", "HMMMMMSOHMMMMMMO", "HMMMMMSOHMMMMMMO", "HMMMMMSOHMMMMMMO",
		"HMMMMMSOHMMMMMMO", "HMMMMMSOHMMMMMMO", "HSSSSSSOHSSSSSSO", "OOOOOOOOOOOOOOOO"
	]
	tex_floor.append(_make_tex(g_grid, {"G": Color("3b7d38"), "L": Color("4c9644"), "D": Color("2e662d"), "Y": Color("e8d358")}))
	tex_floor.append(_make_tex(g_grid, {"G": Color("234d28"), "L": Color("2f6334"), "D": Color("19381d"), "Y": Color("58b878")}))
	tex_floor.append(_make_tex(g_grid, {"G": Color("cfa65b"), "L": Color("deb973"), "D": Color("b58c43"), "Y": Color("8f6829")}))
	tex_floor.append(_make_tex(g_grid, {"G": Color("343342"), "L": Color("424154"), "D": Color("262530"), "Y": Color("55536b")}))

	tex_wall.append(_make_tex(w_grid, {"O": Color("3a281c"), "M": Color("7d593c"), "H": Color("a67c52"), "S": Color("593e29")}))
	tex_wall.append(_make_tex(w_grid, {"O": Color("1b2b18"), "M": Color("3b5932"), "H": Color("537a46"), "S": Color("283d22")}))
	tex_wall.append(_make_tex(w_grid, {"O": Color("4a3114"), "M": Color("9e6b34"), "H": Color("bf8749"), "S": Color("784e22")}))
	tex_wall.append(_make_tex(w_grid, {"O": Color("14131c"), "M": Color("4f4d66"), "H": Color("6c6a8a"), "S": Color("353447")}))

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

	var pal_npc = {"O": Color("1f1824"), "W": Color("e8edf5"), "S": Color("f5be98"), "G": Color("2e8555"), "Y": Color("f5c542")}
	tex_npc = _make_tex([
		"....OOOOOO......", "...OWWWWWWO.....", "..OWWWWWWWWO....", "..OSSSSSSSSO....",
		"..OSOSOSOSOO....", "...OWWWWWWO.....", "...OWWWWWWO.....", "..OOGGGGGGOO....",
		".OOGGGGGGGGOO...", ".OOGGGGGGGGOO...", ".OOYYYYYYYYOO...", "..OOGGGGGGOO....",
		"..OOGGGGGGOO....", "...OOOOOOOO.....", "................", "................"
	], pal_npc)

	tex_slime = _make_tex([
		"................", "................", ".....OOOOOO.....", "...OOGGGGGGOO...",
		"..OGGLLGGGGGGO..", ".OGGLLGGGGGGGGO.", ".OGGGGGGGGGGGGO.", "OGGGOOGGGGOOGGGO",
		"OGGGWOGGGGWOGGGO", "OGGGGGGGGGGGGGGO", "OGGDDDDDDDDDDGGO", ".OODDDDDDDDDDOO.",
		"..OOOOOOOOOOOO..", "................", "................", "................"
	], {"O": Color("183018"), "G": Color("52c445"), "L": Color("9ef075"), "D": Color("2d822b"), "W": Color("ffffff")})

	tex_bat = _make_tex([
		"................", "................", "OO............OO", "OPO...OOOO...OPO",
		"OPPO.OPPPPO.OPPO", ".OPPOPPRRPPOOPPO", "..OPPPPPPPPPPO..", "...OPPPPPPPPO...",
		"....OOPPPPOO....", ".....OO..OO.....", "................", "................",
		"................", "................", "................", "................"
	], {"O": Color("1a0f26"), "P": Color("7c3aed"), "R": Color("ff3b5c")})

	tex_scorp = _make_tex([
		"......OOOO......", ".....OYYYYO.....", "......OOYYO.....", "..OO..OOOO..OO..",
		".ORROOOOOOOORRO.", "ORROORRRRRROORRO", ".OO.ORWRRWRRO.OO", "....ORRRRRRRO...",
		"...OORRRRRROO...", "..OO.OOOOOO.OO..", "................", "................",
		"................", "................", "................", "................"
	], {"O": Color("291109"), "R": Color("e04f16"), "Y": Color("f5b82e"), "W": Color("ffffff")})

	var pal_h = {"O": Color("24141c"), "R": Color("f02e48"), "L": Color("ff8596"), "E": Color("3b3640")}
	tex_heart_full = _make_tex([".OO..OO.", "ORROORRO", "ORLRRRRO", "ORRRRRRO", ".ORRRRO.", "..ORRO..", "...OO...", "........"], pal_h)
	tex_heart_empty = _make_tex([".OO..OO.", "OEEOOEEO", "OEEEEEEO", "OEEEEEEO", ".OEEEEO.", "..OEEO..", "...OO...", "........"], pal_h)

	var pal_c = {"O": Color("241811"), "W": Color("9c5a28"), "L": Color("c97d3c"), "Y": Color("f5c542"), "D": Color("3b2314")}
	tex_chest_closed = _make_tex([
		"................", "..OOOOOOOOOOOO..", ".OLLLLLLLLLLLLLO", ".OLYYYYYYYYYYLO.",
		".OLLLLLYYLLLLLO.", ".OOOOOOYYOOOOOO.", ".OWWWWWYYWWWWWO.", ".OWWWWWWWWWWWWO.",
		".OWWWWWWWWWWWWO.", ".OWWWWWWWWWWWWO.", "..OOOOOOOOOOOO..", "................",
		"................", "................", "................", "................"
	], pal_c)
	tex_chest_open = _make_tex([
		"..OOOOOOOOOOOO..", ".OLLLLLLLLLLLLLO", ".OOOOOOOOOOOOOO.", ".ODDDDDDDDDDDDO.",
		".ODDDDDDDDDDDDO.", ".OOOOOOYYOOOOOO.", ".OWWWWWYYWWWWWO.", ".OWWWWWWWWWWWWO.",
		".OWWWWWWWWWWWWO.", ".OWWWWWWWWWWWWO.", "..OOOOOOOOOOOO..", "................",
		"................", "................", "................", "................"
	], pal_c)

	tex_key = _make_tex([
		"................", ".....OOOOOO.....", "....OYYYYYYO....", "....OYYOOYYO....",
		"....OYYYYYYO....", ".....OOYYOO.....", "......OYYO......", "......OYYOOO....",
		"......OYYYYO....", "......OYYOOO....", "......OYYYYO....", ".......OOOO.....",
		"................", "................", "................", "................"
	], {"O": Color("2b1e08"), "Y": Color("ffd84d")})

	tex_door = _make_tex([
		"OOOOOOOOOOOOOOOO", "OLLLLLLLLLLLLLLO", "OLSSOLLOOLLOOLLO", "OLSSOLLOOLLOOLLO",
		"OLSSOLLOOLLOOLLO", "OLSSOLLOOLLOOLLO", "OLSSOLLYYYYOOLLO", "OLSSOLLYYYYOOLLO",
		"OLSSOLLOOLLOOLLO", "OLSSOLLOOLLOOLLO", "OLSSOLLOOLLOOLLO", "OLSSOLLOOLLOOLLO",
		"OLSSOLLOOLLOOLLO", "OLLLLLLLLLLLLLLO", "OOOOOOOOOOOOOOOO", "OOOOOOOOOOOOOOOO"
	], {"O": Color("1c1c24"), "S": Color("7a8299"), "L": Color("b0b8cc"), "Y": Color("f5c542")})

	tex_gem = _make_tex([
		"................", ".....OOOOOO.....", "....OCWWWWCO....", "...OCWWCCCCCO...",
		"..OCCCCCCCCBBO..", "..OCCCCCCCCBBO..", "...OCCCCCCBBO...", "....OCCCCBBO....",
		".....OCCBBO.....", "......OBBO......", ".......OO.......", "................",
		"................", "................", "................", "................"
	], {"O": Color("1a1429"), "C": Color("38d9ff"), "W": Color("ffffff"), "B": Color("1d85d1")})
func _biome_idx() -> int:
	if room.x < 2 and room.y < 2: return 0
	if room.x >= 2 and room.y < 2: return 1
	if room.x < 2 and room.y >= 2: return 2
	return 3

func _show_msg(txt: String):
	msg_text = txt
	msg_timer = 3.8

func _add_enemy(pos: Vector2, etype: int, hp: int, is_boss := false):
	enemies.append({"pos": pos, "type": etype, "hp": hp, "hit": 0.0, "phase": rand_range(0, 6.0), "boss": is_boss, "shoot_cd": 2.0})

func _load_room(r: Vector2):
	room = r
	walls.clear()
	enemies.clear()
	projectiles.clear()
	chest_rect = Rect2()
	chest_id = ""
	door_rect = Rect2()
	npc_pos = Vector2(-100, -100)
	gem_pos = Vector2(-100, -100)
	heart_drop = Vector2(-100, -100)

	var open_n := room.y > 0
	var open_s := room.y < 3
	var open_w := room.x > 0
	var open_e := room.x < 3

	if room == Vector2(2, 1): open_s = false
	if room == Vector2(2, 2): open_n = false
	if room == Vector2(3, 1): open_s = false
	if room == Vector2(3, 2): open_n = false

	if not open_n: walls.append(Rect2(0, 0, 320, 16))
	else:
		walls.append(Rect2(0, 0, 128, 16))
		walls.append(Rect2(192, 0, 128, 16))
	if not open_s: walls.append(Rect2(0, 164, 320, 16))
	else:
		walls.append(Rect2(0, 164, 128, 16))
		walls.append(Rect2(192, 164, 128, 16))
	if not open_w: walls.append(Rect2(0, 0, 16, 180))
	else:
		walls.append(Rect2(0, 0, 16, 64))
		walls.append(Rect2(0, 112, 16, 68))
	if not open_e: walls.append(Rect2(304, 0, 16, 180))
	else:
		walls.append(Rect2(304, 0, 16, 64))
		walls.append(Rect2(304, 112, 16, 68))

	var key := "%d,%d" % [int(room.x), int(room.y)]
	match key:
		"0,0":
			npc_pos = Vector2(160, 46)
			npc_msg = "Tetua: Ambil Busur di (1,1) & Kunci di Gurun!"
			walls.append(Rect2(64, 48, 32, 32))
		"1,0":
			_show_msg("Padang Rumput Timur")
			walls.append(Rect2(144, 64, 32, 32))
			_add_enemy(Vector2(90, 50), 0, 2)
			_add_enemy(Vector2(240, 120), 0, 2)
		"0,1":
			_show_msg("Reruntuhan Padang Rumput")
			walls.append(Rect2(80, 96, 48, 16))
			_add_enemy(Vector2(210, 60), 0, 2)
			_add_enemy(Vector2(230, 130), 0, 2)
		"1,1":
			_show_msg("Kuil Busur Kuno")
			chest_id = "bow"
			chest_reward = "Dapat BUSUR PANAH (Tombol B)!"
			chest_rect = Rect2(152, 80, 16, 16)
			_add_enemy(Vector2(80, 50), 0, 2)
			_add_enemy(Vector2(240, 130), 0, 2)
		"2,0":
			_show_msg("Perbatasan Hutan Gelap")
			walls.append(Rect2(112, 48, 16, 64))
			_add_enemy(Vector2(180, 50), 1, 2)
			_add_enemy(Vector2(220, 130), 1, 2)
		"3,0":
			_show_msg("Sarang Kelelawar")
			chest_id = "sword"
			chest_reward = "PEDANG BAJA! Damage naik 2x!"
			chest_rect = Rect2(248, 44, 16, 16)
			_add_enemy(Vector2(140, 60), 1, 2)
			_add_enemy(Vector2(190, 120), 1, 2)
			_add_enemy(Vector2(250, 110), 1, 2)
		"2,1":
			_show_msg("Rawa Hutan Selatan")
			walls.append(Rect2(80, 64, 32, 32))
			walls.append(Rect2(208, 64, 32, 32))
			_add_enemy(Vector2(160, 50), 0, 3)
			_add_enemy(Vector2(160, 130), 1, 2)
		"3,1":
			_show_msg("Pohon Keramat Hutan")
			chest_id = "hp"
			chest_reward = "HEART CONTAINER! Max Nyawa +1!"
			chest_rect = Rect2(240, 82, 16, 16)
			_add_enemy(Vector2(150, 55), 1, 2)
			_add_enemy(Vector2(180, 135), 1, 2)
		"0,2":
			_show_msg("Gurun Pasir Panas")
			walls.append(Rect2(96, 64, 32, 32))
			_add_enemy(Vector2(200, 60), 2, 3)
			_add_enemy(Vector2(220, 130), 2, 3)
		"1,2":
			_show_msg("Gerbang Kastil di Timur")
			if not door_unlocked:
				door_rect = Rect2(304, 64, 16, 48)
				walls.append(door_rect)
			_add_enemy(Vector2(160, 50), 2, 3)
			_add_enemy(Vector2(180, 130), 0, 3)
		"0,3":
			_show_msg("Oase Tersembunyi")
			chest_id = "key"
			chest_reward = "Dapat KUNCI KASTIL EMAS!"
			chest_rect = Rect2(64, 120, 16, 16)
			_add_enemy(Vector2(160, 70), 2, 3)
			_add_enemy(Vector2(220, 110), 2, 3)
		"1,3":
			npc_pos = Vector2(160, 126)
			npc_msg = "Pengembara: +15 Panah! Kalahkan Raja di (3,3)!"
			heart_drop = Vector2(230, 126)
			_add_enemy(Vector2(120, 55), 2, 3)
		"2,2":
			_show_msg("Aula Kastil Kegelapan")
			walls.append(Rect2(112, 48, 16, 80))
			_add_enemy(Vector2(190, 55), 2, 3)
			_add_enemy(Vector2(210, 130), 1, 3)
		"3,2":
			_show_msg("Menara Penjaga Kastil")
			heart_drop = Vector2(256, 48)
			_add_enemy(Vector2(140, 60), 2, 4)
			_add_enemy(Vector2(200, 120), 1, 3)
		"2,3":
			_show_msg("Lorong Bawah Kastil")
			walls.append(Rect2(96, 64, 32, 32))
			_add_enemy(Vector2(170, 55), 2, 4)
			_add_enemy(Vector2(220, 125), 2, 4)
		"3,3":
			if not boss_defeated:
				_show_msg("BOSS: RAJA KEGELAPAN!")
				_add_enemy(Vector2(215, 90), 0, 14, true)
			elif not quest_cleared:
				gem_pos = Vector2(215, 90)
func _setup_virtual_controls():
	btn_rects["UP"] = Rect2(32, 112, 22, 22)
	btn_rects["DOWN"] = Rect2(32, 152, 22, 22)
	btn_rects["LEFT"] = Rect2(10, 132, 22, 22)
	btn_rects["RIGHT"] = Rect2(54, 132, 22, 22)
	btn_rects["ATK"] = Rect2(276, 134, 30, 30)
	btn_rects["BOW"] = Rect2(238, 140, 26, 26)

func _input(event):
	if event is InputEventScreenTouch:
		var p = event.position
		if event.pressed:
			if btn_rects["ATK"].has_point(p) and attack_timer <= 0:
				_trigger_attack()
			elif btn_rects["BOW"].has_point(p) and has_bow:
				_shoot_arrow()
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

func _shoot_arrow():
	if arrows_count <= 0:
		_show_msg("Anak panah habis! Temui Pengembara (1,3)")
		return
	arrows_count -= 1
	_play_sfx(snd_slash)
	projectiles.append({"pos": player_pos + player_dir * 8.0, "vel": player_dir * 165.0, "from_player": true})

func _trigger_attack():
	attack_timer = 0.18
	var hit_any := false
	var killed_any := false
	var sword_box = Rect2(player_pos + player_dir * 13.0 - Vector2(8, 8), Vector2(16, 16))

	if chest_rect.size.x > 0 and not opened_chests.has(chest_id) and sword_box.intersects(chest_rect):
		opened_chests[chest_id] = true
		hit_any = true
		_show_msg(chest_reward)
		if chest_id == "bow":
			has_bow = true
			arrows_count += 15
		elif chest_id == "sword":
			sword_dmg = 2
		elif chest_id == "hp":
			max_hp += 1
			player_hp = max_hp
		elif chest_id == "key":
			has_key = true

	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		var rad := 14.0 if e["boss"] else 7.5
		if sword_box.intersects(Rect2(e["pos"] - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))):
			hit_any = true
			e["hp"] -= sword_dmg
			e["hit"] = 0.2
			var kp = e["pos"] + player_dir * (6.0 if e["boss"] else 15.0)
			if not _collides_wall(kp): e["pos"] = kp
			if e["hp"] <= 0:
				killed_any = true
				if e["boss"]:
					boss_defeated = true
					gem_pos = e["pos"]
					_show_msg("RAJA KALAH! Ambil Permata Kaze!")
				enemies.remove(i)

	if killed_any: _play_sfx(snd_kill)
	elif hit_any: _play_sfx(snd_hit)
	else: _play_sfx(snd_slash)

func _process(delta):
	anim_time += delta
	if msg_timer > 0: msg_timer -= delta

	var move = touch_dir
	if Input.is_action_pressed("ui_up"): move.y -= 1
	if Input.is_action_pressed("ui_down"): move.y += 1
	if Input.is_action_pressed("ui_left"): move.x -= 1
	if Input.is_action_pressed("ui_right"): move.x += 1
	if Input.is_action_just_pressed("ui_accept") and attack_timer <= 0: _trigger_attack()

	is_moving = move.length() > 0
	if is_moving:
		move = move.normalized()
		player_dir = move
		var next_pos = player_pos + move * player_speed * delta
		if not _collides_wall(next_pos): player_pos = next_pos

	if npc_pos.x > 0 and player_pos.distance_to(npc_pos) < 18.0 and msg_timer <= 0.5:
		_show_msg(npc_msg)
		if room == Vector2(1, 3) and has_bow and arrows_count < 15:
			arrows_count = 15

	if room == Vector2(1, 2) and not door_unlocked and has_key:
		if player_pos.distance_to(Vector2(296, 88)) < 20.0:
			door_unlocked = true
			_play_sfx(snd_kill)
			_show_msg("Gerbang Kastil Terbuka!")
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
		_show_msg("TAMAT! Permata Kaze Berhasil Diraih!")

	if player_pos.x > 316 and room.x < 3:
		player_pos.x = 12
		_load_room(room + Vector2(1, 0))
	elif player_pos.x < 4 and room.x > 0:
		player_pos.x = 308
		_load_room(room - Vector2(1, 0))
	elif player_pos.y > 176 and room.y < 3:
		player_pos.y = 12
		_load_room(room + Vector2(0, 1))
	elif player_pos.y < 4 and room.y > 0:
		player_pos.y = 168
		_load_room(room - Vector2(0, 1))

	if attack_timer > 0: attack_timer -= delta
	if invuln_timer > 0: invuln_timer -= delta
	for i in range(projectiles.size() - 1, -1, -1):
		var pr = projectiles[i]
		pr["pos"] += pr["vel"] * delta
		if _collides_wall(pr["pos"]):
			projectiles.remove(i)
			continue
		if pr["from_player"]:
			var hit_e := false
			for j in range(enemies.size() - 1, -1, -1):
				var e = enemies[j]
				var rad := 14.0 if e["boss"] else 8.0
				if pr["pos"].distance_to(e["pos"]) < rad:
					e["hp"] -= 1
					e["hit"] = 0.2
					hit_e = true
					if e["hp"] <= 0:
						_play_sfx(snd_kill)
						if e["boss"]:
							boss_defeated = true
							gem_pos = e["pos"]
							_show_msg("RAJA KALAH! Ambil Permata Kaze!")
						enemies.remove(j)
					else:
						_play_sfx(snd_hit)
					break
			if hit_e: projectiles.remove(i)
		else:
			if pr["pos"].distance_to(player_pos) < 9.0 and invuln_timer <= 0:
				player_hp -= 1
				invuln_timer = 1.0
				_play_sfx(snd_hurt)
				projectiles.remove(i)

	for e in enemies:
		e["phase"] += delta * 6.0
		if e["hit"] > 0:
			e["hit"] -= delta
			continue
		var spd := 30.0 if e["boss"] else (38.0 if e["type"] == 1 else 24.0)
		var to_p = (player_pos - e["pos"]).normalized()
		var next_e = e["pos"] + to_p * spd * delta
		if not _collides_wall(next_e): e["pos"] = next_e

		if e["boss"]:
			e["shoot_cd"] -= delta
			if e["shoot_cd"] <= 0:
				e["shoot_cd"] = 2.2
				projectiles.append({"pos": e["pos"], "vel": to_p * 85.0, "from_player": false})

		var hdist := 17.0 if e["boss"] else 10.5
		if e["pos"].distance_to(player_pos) < hdist and invuln_timer <= 0:
			player_hp -= 1
			invuln_timer = 1.0
			_play_sfx(snd_hurt)

	if player_hp <= 0:
		player_hp = max_hp
		player_pos = Vector2(160, 96)
		_show_msg("Kamu tumbang! Bangkit di Desa...")
		_load_room(Vector2(0, 0))

	update()

func _collides_wall(pos: Vector2) -> bool:
	var p_rect = Rect2(pos - Vector2(5, 5), Vector2(10, 10))
	for w in walls:
		if p_rect.intersects(w): return true
	return false

func _draw():
	var b := _biome_idx()
	for y in range(0, 180, 16):
		for x in range(0, 320, 16):
			draw_texture(tex_floor[b], Vector2(x, y))

	for w in walls:
		var wy = w.position.y
		while wy < w.position.y + w.size.y:
			var wx = w.position.x
			while wx < w.position.x + w.size.x:
				draw_texture(tex_wall[b], Vector2(wx, wy))
				wx += 16
			wy += 16

	if door_rect.size.x > 0 and not door_unlocked:
		for dy in range(64, 112, 16): draw_texture(tex_door, Vector2(304, dy))

	if chest_rect.size.x > 0:
		draw_texture(tex_chest_open if opened_chests.has(chest_id) else tex_chest_closed, chest_rect.position)

	if npc_pos.x > 0:
		draw_rect(Rect2(npc_pos + Vector2(-5, 5), Vector2(10, 3)), Color(0, 0, 0, 0.35))
		draw_texture(tex_npc, npc_pos - Vector2(8, 8))

	if heart_drop.x > 0: draw_texture(tex_heart_full, heart_drop - Vector2(4, 4))
	if gem_pos.x > 0: draw_texture(tex_gem, gem_pos - Vector2(8, 8 + sin(anim_time * 5.0) * 2.0))

	for e in enemies:
		var bounce = abs(sin(e["phase"])) * 2.5
		var mod = Color(1.0, 0.35, 0.35, 1.0) if e["hit"] > 0 else Color(1, 1, 1, 1)
		if e["boss"]:
			draw_rect(Rect2(e["pos"] + Vector2(-11, 9), Vector2(22, 5)), Color(0, 0, 0, 0.4))
			draw_texture_rect(tex_slime, Rect2(e["pos"] - Vector2(16, 16 + bounce), Vector2(32, 32)), false, Color(0.7, 0.2, 0.9) if e["hit"] <= 0 else mod)
		else:
			var etex = tex_slime if e["type"] == 0 else (tex_bat if e["type"] == 1 else tex_scorp)
			draw_rect(Rect2(e["pos"] + Vector2(-5, 4), Vector2(10, 3)), Color(0, 0, 0, 0.35))
			draw_texture(etex, e["pos"] - Vector2(8, 8 + bounce), mod)

	for pr in projectiles:
		if pr["from_player"]:
			var dir = pr["vel"].normalized()
			draw_line(pr["pos"] - dir * 5.0, pr["pos"] + dir * 5.0, Color(0.95, 0.85, 0.3), 2.0)
		else:
			draw_circle(pr["pos"], 3.5, Color(0.9, 0.2, 1.0))

	draw_rect(Rect2(player_pos + Vector2(-5, 5), Vector2(10, 3)), Color(0, 0, 0, 0.35))
	var p_mod = Color(1, 1, 1, 0.45) if invuln_timer > 0 else Color(1, 1, 1, 1)
	var cur_tex = tex_player_walk if (is_moving and int(anim_time * 10) % 2 == 1) else tex_player_idle
	draw_texture(cur_tex, player_pos - Vector2(8, 8), p_mod)

	if attack_timer > 0:
		var s_center = player_pos + player_dir * 11.0
		var perp = Vector2(-player_dir.y, player_dir.x)
		var scol = Color(0.4, 0.9, 1.0) if sword_dmg > 1 else Color(0.95, 0.95, 1.0)
		draw_line(s_center - perp * 9.0, s_center + perp * 9.0, Color(0.7, 0.95, 1.0, 0.8), 3.0)
		draw_line(player_pos + player_dir * 5.0, player_pos + player_dir * 16.0, scol, 2.5)

	for i in range(max_hp):
		draw_texture(tex_heart_full if i < player_hp else tex_heart_empty, Vector2(18 + i * 9, 4))

	if has_bow:
		draw_string(ui_font, Vector2(92, 12), "B:%d" % arrows_count, Color(1, 0.9, 0.4))
	if has_key: draw_texture(tex_key, Vector2(246, 1))
	if quest_cleared: draw_texture(tex_gem, Vector2(228, 1))

	for mx in range(4):
		for my in range(4):
			var m_col = Color(1.0, 0.9, 0.2) if room == Vector2(mx, my) else Color(0.15, 0.15, 0.2, 0.75)
			draw_rect(Rect2(272 + mx * 7, 3 + my * 4, 5, 3), m_col)

	if msg_timer > 0 or quest_cleared:
		draw_rect(Rect2(44, 18, 232, 14), Color(0.1, 0.08, 0.14, 0.82))
		draw_string(ui_font, Vector2(50, 28), msg_text, Color(1, 0.95, 0.75))

	for key in btn_rects:
		var r: Rect2 = btn_rects[key]
		if key == "ATK":
			draw_circle(r.get_center(), 14.0, Color(0.95, 0.72, 0.18, 0.5))
			draw_string(ui_font, r.get_center() - Vector2(3, -4), "A", Color(1, 1, 1))
		elif key == "BOW":
			if has_bow:
				draw_circle(r.get_center(), 12.0, Color(0.25, 0.75, 0.95, 0.5))
				draw_string(ui_font, r.get_center() - Vector2(3, -4), "B", Color(1, 1, 1))
		else:
			draw_rect(r, Color(1, 1, 1, 0.25))
			draw_rect(r, Color(1, 1, 1, 0.5), false, 1.0)
