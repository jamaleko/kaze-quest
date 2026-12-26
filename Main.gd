extends Node2D

const SAVE_PATH := "user://kazequest_save.json"

var game_state := "TITLE"
var has_save := false
var bgm_enabled := true
var ending_timer := 0.0

var player_pos := Vector2(160, 96)
var player_dir := Vector2.DOWN
var player_speed := 70.0
var player_hp := 5
var max_hp := 5
var sword_dmg := 1
var invuln_timer := 0.0
var anim_time := 0.0
var is_moving := false
var attack_timer := 0.0

var room := Vector2(0, 0)
var visited_rooms := {}
var chest_map := {}
var miniboss_map := {}
var boss_room := "3,3"

var has_bow := false
var arrows_count := 0
var has_key := false
var seals := 0
var defeated_minibosses := {}
var opened_chests := {}
var door_unlocked := false
var boss_defeated := false
var quest_cleared := false

var msg_text := ""
var msg_timer := 0.0

var enemies := []
var projectiles := []
var walls := []
var chest_rect := Rect2()
var chest_id := ""
var door_rect := Rect2()
var seal_gate_rect := Rect2()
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
var bgm_player: AudioStreamPlayer
var snd_slash: AudioStream
var snd_hit: AudioStream
var snd_kill: AudioStream
var snd_hurt: AudioStream

var dpad_touch_id := -1
var touch_dir := Vector2.ZERO
var btn_rects := {}
var menu_rects := {}
var ui_font: Font
func _ready():
	seed(OS.get_ticks_usec())
	randomize()
	ui_font = Control.new().get_font("font")
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)
	_generate_pixel_textures()
	_setup_audio()
	_setup_virtual_controls()
	has_save = _load_game()
	if not has_save:
		_init_new_game(false)

func _handle_back_action():
	if game_state == "PLAY":
		game_state = "PAUSE"
		_save_game()
	elif game_state == "PAUSE":
		game_state = "PLAY"
	elif game_state == "ENDING":
		game_state = "TITLE"
	elif game_state == "TITLE":
		get_tree().quit()

func _notification(what):
	if what == MainLoop.NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_action()
	elif what == MainLoop.NOTIFICATION_WM_QUIT_REQUEST or what == MainLoop.NOTIFICATION_WM_FOCUS_OUT:
		if game_state == "PLAY" or game_state == "PAUSE":
			_save_game()

func _setup_audio():
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	bgm_player = AudioStreamPlayer.new()
	add_child(bgm_player)
	snd_slash = load("res://slash.wav")
	snd_hit = load("res://hit.wav")
	snd_kill = load("res://kill.wav")
	snd_hurt = load("res://hurt.wav")
	var bgm_stream = load("res://bgm.wav")
	if bgm_stream:
		if bgm_stream is AudioStreamSample:
			bgm_stream.loop_mode = AudioStreamSample.LOOP_FORWARD
			bgm_stream.loop_end = int(bgm_stream.get_length() * bgm_stream.mix_rate)
		bgm_player.stream = bgm_stream
		if bgm_enabled:
			bgm_player.play()

func _toggle_bgm():
	bgm_enabled = not bgm_enabled
	if bgm_enabled:
		if not bgm_player.playing: bgm_player.play()
	else:
		bgm_player.stop()
	_save_game()

func _play_sfx(stream: AudioStream):
	if sfx_player and stream:
		sfx_player.stream = stream
		sfx_player.play()
func _init_new_game(start_now := true):
	seed(OS.get_ticks_usec() + randi())
	randomize()
	player_pos = Vector2(160, 96)
	player_dir = Vector2.DOWN
	player_hp = 5
	max_hp = 5
	sword_dmg = 1
	has_bow = false
	arrows_count = 0
	has_key = false
	seals = 0
	defeated_minibosses.clear()
	opened_chests.clear()
	visited_rooms.clear()
	door_unlocked = false
	boss_defeated = false
	quest_cleared = false
	ending_timer = 0.0

	var chest_spots := ["1,0", "0,1", "1,1", "2,0", "3,0", "3,1", "0,2", "0,3"]
	for i in range(chest_spots.size() - 1, 0, -1):
		var j = randi() % (i + 1)
		var tmp = chest_spots[i]
		chest_spots[i] = chest_spots[j]
		chest_spots[j] = tmp
	chest_map.clear()
	chest_map[chest_spots[0]] = "bow"
	chest_map[chest_spots[1]] = "sword"
	chest_map[chest_spots[2]] = "hp"
	chest_map[chest_spots[3]] = "key"

	miniboss_map.clear()
	var forest_rooms := ["2,0", "2,1", "3,0", "3,1"]
	var desert_rooms := ["0,2", "0,3", "1,2"]
	var castle_front := ["2,2", "3,2", "2,3"]
	miniboss_map[forest_rooms[randi() % forest_rooms.size()]] = 1
	miniboss_map[desert_rooms[randi() % desert_rooms.size()]] = 2
	miniboss_map[castle_front[randi() % castle_front.size()]] = 3
	boss_room = "3,3"

	_load_room(Vector2(0, 0))
	_show_msg("Tetua: Kumpulkan 3 Segel & Kunci!")
	if start_now:
		game_state = "PLAY"
		_save_game()

func _save_game():
	var data := {
		"bgm_enabled": bgm_enabled,
		"px": player_pos.x, "py": player_pos.y,
		"rx": room.x, "ry": room.y,
		"hp": player_hp, "max_hp": max_hp, "dmg": sword_dmg,
		"has_bow": has_bow, "arrows": arrows_count, "has_key": has_key,
		"seals": seals, "door": door_unlocked,
		"boss_def": boss_defeated, "cleared": quest_cleared,
		"boss_room": boss_room, "chest_map": chest_map,
		"miniboss_map": miniboss_map, "opened_chests": opened_chests,
		"defeated_mb": defeated_minibosses, "visited": visited_rooms
	}
	var f := File.new()
	if f.open(SAVE_PATH, File.WRITE) == OK:
		f.store_string(to_json(data))
		f.close()
		has_save = true
func _load_game() -> bool:
	var f := File.new()
	if not f.file_exists(SAVE_PATH): return false
	if f.open(SAVE_PATH, File.READ) != OK: return false
	var res = parse_json(f.get_as_text())
	f.close()
	if typeof(res) != TYPE_DICTIONARY: return false

	bgm_enabled = res.get("bgm_enabled", true)
	if bgm_player:
		if bgm_enabled and not bgm_player.playing: bgm_player.play()
		elif not bgm_enabled: bgm_player.stop()

	player_pos = Vector2(res.get("px", 160), res.get("py", 96))
	player_hp = int(res.get("hp", 5))
	max_hp = int(res.get("max_hp", 5))
	sword_dmg = int(res.get("dmg", 1))
	has_bow = res.get("has_bow", false)
	arrows_count = int(res.get("arrows", 0))
	has_key = res.get("has_key", false)
	seals = int(res.get("seals", 0))
	door_unlocked = res.get("door", false)
	boss_defeated = res.get("boss_def", false)
	quest_cleared = res.get("cleared", false)
	boss_room = res.get("boss_room", "3,3")
	chest_map = res.get("chest_map", {})
	miniboss_map = res.get("miniboss_map", {})
	opened_chests = res.get("opened_chests", {})
	defeated_minibosses = res.get("defeated_mb", {})
	visited_rooms = res.get("visited", {})
	_load_room(Vector2(res.get("rx", 0), res.get("ry", 0)))
	return true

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
	msg_timer = 3.6

func _add_enemy(pos: Vector2, etype: int, hp: int, tier := 0):
	enemies.append({"pos": pos, "type": etype, "hp": hp, "hit": 0.0, "phase": rand_range(0, 6.0), "tier": tier, "shoot_cd": 2.0, "avoid_dir": Vector2.ZERO, "avoid_t": 0.0})
func _load_room(r: Vector2):
	room = r
	var rkey := "%d,%d" % [int(room.x), int(room.y)]
	visited_rooms[rkey] = true
	walls.clear()
	enemies.clear()
	projectiles.clear()
	chest_rect = Rect2()
	chest_id = ""
	door_rect = Rect2()
	seal_gate_rect = Rect2()
	npc_pos = Vector2(-100, -100)
	gem_pos = Vector2(-100, -100)
	heart_drop = Vector2(-100, -100)

	var open_n := room.y > 0
	var open_s := room.y < 3
	var open_w := room.x > 0
	var open_e := room.x < 3
	if room == Vector2(2, 1) or room == Vector2(3, 1): open_s = false
	if room == Vector2(2, 2) or room == Vector2(3, 2): open_n = false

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

	if rkey == "0,0":
		npc_pos = Vector2(160, 44)
		npc_msg = "Tetua: Cari 3 Segel Mini-Boss & Kunci Emas!"
		walls.append(Rect2(64, 48, 32, 32))
	elif rkey == "1,3":
		npc_pos = Vector2(160, 128)
		npc_msg = "Pengembara: +15 Panah! Waspada Raja Kegelapan!"
		heart_drop = Vector2(236, 128)
	else:
		walls.append(Rect2(80, 56, 16, 32))
		walls.append(Rect2(224, 96, 16, 32))

	if rkey == "1,2" and not door_unlocked:
		door_rect = Rect2(296, 64, 16, 48)
		walls.append(door_rect)

	if rkey == "3,2" and seals < 3:
		seal_gate_rect = Rect2(128, 156, 64, 16)
		walls.append(seal_gate_rect)
	elif rkey == "2,3" and seals < 3:
		seal_gate_rect = Rect2(296, 64, 16, 48)
		walls.append(seal_gate_rect)

	if chest_map.has(rkey):
		chest_id = chest_map[rkey]
		chest_rect = Rect2(152, 82, 16, 16)

	var b := _biome_idx()
	if rkey == boss_room:
		if not boss_defeated:
			_show_msg("BOSS AKHIR: RAJA KEGELAPAN!")
			_add_enemy(Vector2(215, 90), 0, 15, 2)
		elif not quest_cleared:
			gem_pos = Vector2(215, 90)
	elif miniboss_map.has(rkey) and not defeated_minibosses.has(rkey):
		_show_msg("PENJAGA SEGEL MUNCUL!")
		_add_enemy(Vector2(210, 90), b, 7, 1)
	elif rkey != "0,0":
		_add_enemy(Vector2(115, 48), b % 3, 2 + b / 2, 0)
		_add_enemy(Vector2(235, 132), (b + 1) % 3, 2 + b / 2, 0)
func _setup_virtual_controls():
	btn_rects["UP"] = Rect2(31, 113, 20, 20)
	btn_rects["DOWN"] = Rect2(31, 153, 20, 20)
	btn_rects["LEFT"] = Rect2(11, 133, 20, 20)
	btn_rects["RIGHT"] = Rect2(51, 133, 20, 20)
	btn_rects["ATK"] = Rect2(276, 134, 30, 30)
	btn_rects["BOW"] = Rect2(238, 140, 26, 26)
	btn_rects["PAUSE"] = Rect2(298, 22, 16, 14)

	menu_rects["MAIN"] = Rect2(95, 84, 130, 20)
	menu_rects["NEW"] = Rect2(95, 108, 130, 20)
	menu_rects["BGM"] = Rect2(95, 132, 130, 20)
	menu_rects["QUIT"] = Rect2(95, 156, 130, 20)

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.scancode == KEY_BACK or event.scancode == 16777217 or event.scancode == KEY_ESCAPE:
			_handle_back_action()
			get_tree().set_input_as_handled()
			return

	if event is InputEventScreenTouch and event.pressed:
		var p = event.position
		if game_state == "ENDING":
			if ending_timer > 1.5: game_state = "TITLE"
			return
		if game_state == "TITLE":
			if menu_rects["MAIN"].has_point(p):
				if has_save:
					_load_game()
					game_state = "PLAY"
				else: _init_new_game(true)
			elif menu_rects["NEW"].has_point(p): _init_new_game(true)
			elif menu_rects["BGM"].has_point(p): _toggle_bgm()
			elif menu_rects["QUIT"].has_point(p): get_tree().quit()
			return

		if game_state == "PAUSE":
			if menu_rects["MAIN"].has_point(p): game_state = "PLAY"
			elif menu_rects["NEW"].has_point(p): _init_new_game(true)
			elif menu_rects["BGM"].has_point(p): _toggle_bgm()
			elif menu_rects["QUIT"].has_point(p):
				_save_game()
				get_tree().quit()
			return

		if btn_rects["PAUSE"].has_point(p):
			game_state = "PAUSE"
			_save_game()
			return
		if btn_rects["ATK"].has_point(p) and attack_timer <= 0: _trigger_attack()
		elif btn_rects["BOW"].has_point(p) and has_bow: _shoot_arrow()
		elif _get_dpad_dir(p) != Vector2.ZERO:
			dpad_touch_id = event.index
			touch_dir = _get_dpad_dir(p)
	elif event is InputEventScreenTouch and not event.pressed:
		if event.index == dpad_touch_id:
			dpad_touch_id = -1
			touch_dir = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if game_state == "PLAY" and event.index == dpad_touch_id:
			touch_dir = _get_dpad_dir(event.position)
func _get_dpad_dir(p: Vector2) -> Vector2:
	if btn_rects["UP"].has_point(p): return Vector2.UP
	if btn_rects["DOWN"].has_point(p): return Vector2.DOWN
	if btn_rects["LEFT"].has_point(p): return Vector2.LEFT
	if btn_rects["RIGHT"].has_point(p): return Vector2.RIGHT
	return Vector2.ZERO

func _shoot_arrow():
	if arrows_count <= 0:
		_show_msg("Panah habis! Temui Pengembara (1,3)")
		return
	arrows_count -= 1
	_play_sfx(snd_slash)
	projectiles.append({"pos": player_pos + player_dir * 8.0, "vel": player_dir * 165.0, "from_player": true})

func _on_enemy_killed(e: Dictionary):
	var rkey := "%d,%d" % [int(room.x), int(room.y)]
	if e["tier"] == 1:
		defeated_minibosses[rkey] = true
		seals += 1
		if seals >= 3 and seal_gate_rect.size.x > 0:
			walls.erase(seal_gate_rect)
			seal_gate_rect = Rect2()
			_show_msg("3 SEGEL LENGKAP! Gerbang Sihir Terbuka!")
		else:
			_show_msg("SEGEL TERKUMPUL (%d/3)!" % seals)
		_save_game()
	elif e["tier"] == 2:
		boss_defeated = true
		gem_pos = e["pos"]
		_show_msg("RAJA KALAH! Ambil Permata Kaze!")
		_save_game()

func _trigger_attack():
	attack_timer = 0.2
	var hit_any := false
	var killed_any := false
	var sword_box = Rect2(player_pos + player_dir * 13.0 - Vector2(9, 9), Vector2(18, 18))

	if chest_rect.size.x > 0 and not opened_chests.has(chest_id) and sword_box.intersects(chest_rect):
		opened_chests[chest_id] = true
		hit_any = true
		if chest_id == "bow":
			has_bow = true
			arrows_count += 15
			_show_msg("Dapat BUSUR PANAH (Tombol B)!")
		elif chest_id == "sword":
			sword_dmg = 2
			_show_msg("PEDANG BAJA! Damage naik 2x!")
		elif chest_id == "hp":
			max_hp += 1
			player_hp = max_hp
			_show_msg("HEART CONTAINER! Max Nyawa +1!")
		elif chest_id == "key":
			has_key = true
			_show_msg("Dapat KUNCI KASTIL EMAS!")
		_save_game()

	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		var rad := 14.0 if e["tier"] > 0 else 7.5
		if sword_box.intersects(Rect2(e["pos"] - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))):
			if e["tier"] == 2 and seals < 3:
				_show_msg("Raja Kebal! Butuh 3 Segel (%d/3)!" % seals)
				continue
			hit_any = true
			e["hp"] -= sword_dmg
			e["hit"] = 0.2
			var kp = e["pos"] + player_dir * (6.0 if e["tier"] > 0 else 15.0)
			if not _collides_wall(kp): e["pos"] = kp
			if e["hp"] <= 0:
				killed_any = true
				_on_enemy_killed(e)
				enemies.remove(i)

	if killed_any: _play_sfx(snd_kill)
	elif hit_any: _play_sfx(snd_hit)
	else: _play_sfx(snd_slash)
func _move_enemy_smart(e: Dictionary, target: Vector2, spd: float, delta: float):
	var to_p = (target - e["pos"]).normalized()
	if e["avoid_t"] > 0.0:
		e["avoid_t"] -= delta
		var av_pos = e["pos"] + e["avoid_dir"] * spd * delta
		if not _collides_wall(av_pos):
			e["pos"] = av_pos
			return
		else:
			e["avoid_dir"] = -e["avoid_dir"]
			return

	var next_e = e["pos"] + to_p * spd * delta
	if not _collides_wall(next_e):
		e["pos"] = next_e
		return

	var slide_x = e["pos"] + Vector2(sign(to_p.x) * spd * delta, 0)
	if abs(to_p.x) > 0.15 and not _collides_wall(slide_x):
		e["pos"] = slide_x
		return
	var slide_y = e["pos"] + Vector2(0, sign(to_p.y) * spd * delta)
	if abs(to_p.y) > 0.15 and not _collides_wall(slide_y):
		e["pos"] = slide_y
		return

	var perp1 = Vector2(-to_p.y, to_p.x).normalized()
	var perp2 = Vector2(to_p.y, -to_p.x).normalized()
	if not _collides_wall(e["pos"] + perp1 * 8.0):
		e["avoid_dir"] = perp1
		e["avoid_t"] = 0.55
	elif not _collides_wall(e["pos"] + perp2 * 8.0):
		e["avoid_dir"] = perp2
		e["avoid_t"] = 0.55

func _process(delta):
	anim_time += delta
	if game_state == "ENDING":
		ending_timer += delta
		if ending_timer >= 10.5: game_state = "TITLE"
		update()
		return
	if game_state != "PLAY":
		update()
		return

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

	if seals >= 3 and seal_gate_rect.size.x > 0:
		walls.erase(seal_gate_rect)
		seal_gate_rect = Rect2()

	if door_rect.size.x > 0 and not door_unlocked and _collides_wall(player_pos):
		player_pos.x = 284

	if npc_pos.x > 0 and player_pos.distance_to(npc_pos) < 18.0 and msg_timer <= 0.5:
		_show_msg(npc_msg)
		if room == Vector2(1, 3) and has_bow and arrows_count < 15:
			arrows_count = 15
			_save_game()
	if room == Vector2(1, 2) and not door_unlocked:
		if player_pos.distance_to(Vector2(292, 88)) < 22.0:
			if has_key and seals >= 3:
				door_unlocked = true
				_play_sfx(snd_kill)
				_show_msg("Gerbang Kastil Terbuka!")
				_load_room(room)
				_save_game()
			elif msg_timer <= 0.5:
				_show_msg("Butuh Kunci Emas & 3 Segel (%d/3)!" % seals)

	if seal_gate_rect.size.x > 0 and msg_timer <= 0.5:
		if player_pos.distance_to(seal_gate_rect.position + seal_gate_rect.size * 0.5) < 26.0:
			_show_msg("Penghalang Sihir! Butuh 3 Segel (%d/3)!" % seals)

	if heart_drop.x > 0 and player_pos.distance_to(heart_drop) < 14.0:
		player_hp = min(max_hp, player_hp + 2)
		heart_drop = Vector2(-100, -100)
		_play_sfx(snd_hit)
		_show_msg("Nyawa Pulih +2 Hati!")

	if gem_pos.x > 0 and player_pos.distance_to(gem_pos) < 14.0:
		gem_pos = Vector2(-100, -100)
		quest_cleared = true
		player_hp = max_hp
		ending_timer = 0.0
		_play_sfx(snd_kill)
		_save_game()
		game_state = "ENDING"
		return

	var moved_room := false
	if player_pos.x > 316 and room.x < 3:
		player_pos.x = 12
		_load_room(room + Vector2(1, 0))
		moved_room = true
	elif player_pos.x < 4 and room.x > 0:
		player_pos.x = 308
		_load_room(room - Vector2(1, 0))
		moved_room = true
	elif player_pos.y > 176 and room.y < 3:
		player_pos.y = 12
		_load_room(room + Vector2(0, 1))
		moved_room = true
	elif player_pos.y < 4 and room.y > 0:
		player_pos.y = 168
		_load_room(room - Vector2(0, 1))
		moved_room = true
	if moved_room: _save_game()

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
				var rad := 14.0 if e["tier"] > 0 else 8.0
				if pr["pos"].distance_to(e["pos"]) < rad:
					hit_e = true
					if e["tier"] == 2 and seals < 3:
						_show_msg("Raja Kebal! Butuh 3 Segel (%d/3)!" % seals)
						break
					e["hp"] -= 1
					e["hit"] = 0.2
					if e["hp"] <= 0:
						_play_sfx(snd_kill)
						_on_enemy_killed(e)
						enemies.remove(j)
					else: _play_sfx(snd_hit)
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
		var spd := 30.0 if e["tier"] == 2 else (27.0 if e["tier"] == 1 else (38.0 if e["type"] == 1 else 24.0))
		_move_enemy_smart(e, player_pos, spd, delta)
		if e["tier"] > 0:
			e["shoot_cd"] -= delta
			if e["shoot_cd"] <= 0:
				e["shoot_cd"] = 2.0 if e["tier"] == 2 else 2.8
				var to_p = (player_pos - e["pos"]).normalized()
				projectiles.append({"pos": e["pos"], "vel": to_p * 82.0, "from_player": false})
		var hdist := 16.0 if e["tier"] > 0 else 10.5
		if e["pos"].distance_to(player_pos) < hdist and invuln_timer <= 0:
			player_hp -= 1
			invuln_timer = 1.0
			_play_sfx(snd_hurt)

	if player_hp <= 0:
		player_hp = max_hp
		player_pos = Vector2(160, 96)
		_show_msg("Tumbang! Bangkit di Desa...")
		_load_room(Vector2(0, 0))
		_save_game()
	update()
func _collides_wall(pos: Vector2) -> bool:
	var p_rect = Rect2(pos - Vector2(5, 5), Vector2(10, 10))
	for w in walls:
		if p_rect.intersects(w): return true
	return false

func _draw_text_sm(pos: Vector2, txt: String, col: Color, scale_f := 0.55):
	draw_set_transform(pos, 0.0, Vector2(scale_f, scale_f))
	draw_string(ui_font, Vector2.ZERO, txt, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_text_center(cx: float, y: float, txt: String, col: Color, scale_f := 0.55):
	var w = ui_font.get_string_size(txt).x * scale_f
	_draw_text_sm(Vector2(cx - w * 0.5, y), txt, col, scale_f)

func _draw_btn(r: Rect2, label: String, col: Color):
	draw_rect(Rect2(r.position + Vector2(1, 1), r.size), Color(0, 0, 0, 0.65))
	draw_rect(r, col)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color(1, 1, 1, 0.3))
	draw_rect(r, Color(0.95, 0.9, 0.75, 0.8), false)
	var h = ui_font.get_height() * 0.55
	_draw_text_center(r.position.x + r.size.x * 0.5, r.position.y + (r.size.y + h) * 0.5 - 2.0, label, Color.white, 0.55)

func _draw_sword_slash():
	var progress := clamp(1.0 - (attack_timer / 0.2), 0.0, 1.0)
	var center_ang := player_dir.angle()
	var sweep := PI * 0.95
	var start_ang := center_ang - sweep * 0.5
	var cur_ang := start_ang + sweep * progress

	draw_arc(player_pos, 15.5, start_ang, cur_ang, 16, Color(0.25, 0.78, 1.0, 0.75), 4.0)
	draw_arc(player_pos, 14.0, start_ang, cur_ang, 16, Color(0.85, 0.97, 1.0, 0.95), 2.0)

	var sw_dir := Vector2(cos(cur_ang), sin(cur_ang))
	var perp := Vector2(-sw_dir.y, sw_dir.x)
	var hilt := player_pos + sw_dir * 6.0
	var tip := player_pos + sw_dir * 18.0

	draw_line(hilt - perp * 2.5, hilt + perp * 2.5, Color(0.96, 0.78, 0.2), 2.0)
	draw_line(hilt, tip, Color(0.75, 0.83, 0.94), 2.2)
	draw_line(hilt, tip, Color.white, 1.0)


func _draw():
	if game_state == "ENDING":
		draw_rect(Rect2(0, 0, 320, 180), Color(0.04, 0.04, 0.1))
		for s in range(18):
			var sx = fmod(s * 53.0 + anim_time * 12.0, 320.0)
			var sy = fmod(s * 37.0 - anim_time * 18.0 + 180.0, 180.0)
			draw_rect(Rect2(sx, sy, 2, 2), Color(0.4, 0.85, 1.0, 0.6))
		var lift = min(22.0, ending_timer * 6.0)
		draw_texture_rect(tex_player_idle, Rect2(148, 76, 24, 24), false)
		draw_texture_rect(tex_gem, Rect2(150, 56 - lift, 20, 20), false)
		_draw_text_center(160.0, 26.0, "PERMATA KAZE BERHASIL DIRAIH!", Color(1.0, 0.88, 0.3), 0.62)
		if ending_timer > 1.8:
			_draw_text_center(160.0, 114.0, "Kegelapan di Kastil Kaze telah sirna selamanya.", Color(0.88, 0.95, 1.0), 0.54)
		if ending_timer > 3.6:
			_draw_text_center(160.0, 128.0, "Kedamaian kembali menyinari seluruh negeri.", Color(0.88, 0.95, 1.0), 0.54)
		if ending_timer > 5.5:
			_draw_text_center(160.0, 148.0, "KAZE QUEST - CREATED BY JAMALEKO", Color(0.5, 0.9, 0.7), 0.5)
		if ending_timer > 7.0:
			_draw_text_center(160.0, 166.0, "(Ketuk layar untuk ke Title Screen)", Color(0.7, 0.7, 0.8), 0.48)
		return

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

	if game_state == "TITLE":
		draw_rect(Rect2(0, 0, 320, 180), Color(0.06, 0.05, 0.1, 0.82))
		_draw_text_center(160.0, 42.0, "KAZE QUEST", Color(1.0, 0.85, 0.25), 0.95)
		_draw_text_center(160.0, 58.0, "16-Bit Action Adventure", Color(0.75, 0.9, 1.0), 0.55)
		_draw_btn(menu_rects["MAIN"], "LANJUTKAN" if has_save else "MULAI MAIN", Color(0.2, 0.65, 0.35))
		_draw_btn(menu_rects["NEW"], "MULAI BARU", Color(0.25, 0.45, 0.75))
		_draw_btn(menu_rects["BGM"], "BGM: ON" if bgm_enabled else "BGM: OFF", Color(0.55, 0.4, 0.2))
		_draw_btn(menu_rects["QUIT"], "KELUAR GAME", Color(0.65, 0.2, 0.25))
		return

	if door_rect.size.x > 0 and not door_unlocked:
		for dy in range(64, 112, 16): draw_texture(tex_door, Vector2(296, dy))
	if seal_gate_rect.size.x > 0:
		draw_rect(seal_gate_rect, Color(0.45, 0.15, 0.85, 0.75))
		draw_rect(seal_gate_rect, Color(0.85, 0.65, 1.0, 0.9), false)

	if chest_rect.size.x > 0:
		draw_texture(tex_chest_open if opened_chests.has(chest_id) else tex_chest_closed, chest_rect.position)
	if npc_pos.x > 0:
		draw_texture(tex_npc, npc_pos - Vector2(8, 8))
	if heart_drop.x > 0:
		draw_texture(tex_heart_full, heart_drop - Vector2(4, 4))
	if gem_pos.x > 0:
		draw_texture(tex_gem, gem_pos - Vector2(8, 8))

	for e in enemies:
		var tex_e = tex_slime if e["type"] == 0 else (tex_bat if e["type"] == 1 else tex_scorp)
		var mod = Color(2.5, 0.5, 0.5) if e["hit"] > 0 else (Color(0.8, 0.4, 1.0) if e["tier"] == 2 else (Color(1.0, 0.75, 0.3) if e["tier"] == 1 else Color.white))
		if e["tier"] > 0:
			var sc = 28 if e["tier"] == 2 else 22
			draw_texture_rect(tex_e, Rect2(e["pos"] - Vector2(sc * 0.5, sc * 0.5), Vector2(sc, sc)), false, mod)
		else:
			draw_texture(tex_e, e["pos"] - Vector2(8, 8), mod)

	for pr in projectiles:
		draw_rect(Rect2(pr["pos"] - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.9, 0.3) if pr["from_player"] else Color(1.0, 0.25, 0.55))

	if invuln_timer <= 0 or int(anim_time * 16) % 2 == 0:
		var p_tex = tex_player_walk if (is_moving and int(anim_time * 8) % 2 == 1) else tex_player_idle
		draw_texture(p_tex, player_pos - Vector2(8, 8))
	if attack_timer > 0:
		_draw_sword_slash()

	for h in range(max_hp):
		draw_texture(tex_heart_full if h < player_hp else tex_heart_empty, Vector2(6 + h * 9, 5))
	if has_bow:
		_draw_text_sm(Vector2(74, 12), "B:%d" % arrows_count, Color(0.95, 0.9, 0.4), 0.58)
	_draw_text_sm(Vector2(112, 12), "Segel:%d/3" % seals, Color(0.65, 0.95, 1.0), 0.58)
	if has_key:
		draw_texture(tex_key, Vector2(174, 2))
	if quest_cleared:
		draw_texture(tex_gem, Vector2(192, 2))

	for mx in range(4):
		for my in range(4):
			var mk = "%d,%d" % [mx, my]
			var mc = Color(0.95, 0.8, 0.2) if (mx == int(room.x) and my == int(room.y)) else (Color(0.35, 0.75, 0.45) if visited_rooms.has(mk) else Color(0.15, 0.15, 0.22))
			draw_rect(Rect2(280 + mx * 8, 4 + my * 4, 7, 3), mc)

	_draw_btn(btn_rects["PAUSE"], "II", Color(0.18, 0.2, 0.32, 0.85))

	if msg_timer > 0:
		draw_rect(Rect2(34, 19, 252, 14), Color(0.05, 0.05, 0.1, 0.88))
		draw_rect(Rect2(34, 19, 252, 14), Color(0.95, 0.8, 0.3, 0.6), false)
		_draw_text_center(160.0, 29.0, msg_text, Color(1.0, 0.95, 0.75), 0.55)

	draw_rect(Rect2(31, 133, 20, 20), Color(0.12, 0.14, 0.22, 0.55))
	for k in ["UP", "DOWN", "LEFT", "RIGHT"]:
		var r = btn_rects[k]
		draw_rect(r, Color(0.18, 0.2, 0.32, 0.65))
		draw_rect(r, Color(0.85, 0.9, 1.0, 0.45), false)
		var c = r.position + r.size * 0.5
		if k == "UP": draw_colored_polygon(PoolVector2Array([c + Vector2(0, -4), c + Vector2(-4, 3), c + Vector2(4, 3)]), Color(1, 1, 1, 0.75))
		elif k == "DOWN": draw_colored_polygon(PoolVector2Array([c + Vector2(0, 4), c + Vector2(-4, -3), c + Vector2(4, -3)]), Color(1, 1, 1, 0.75))
		elif k == "LEFT": draw_colored_polygon(PoolVector2Array([c + Vector2(-4, 0), c + Vector2(3, -4), c + Vector2(3, 4)]), Color(1, 1, 1, 0.75))
		elif k == "RIGHT": draw_colored_polygon(PoolVector2Array([c + Vector2(4, 0), c + Vector2(-3, -4), c + Vector2(-3, 4)]), Color(1, 1, 1, 0.75))

	var ac = btn_rects["ATK"].position + Vector2(15, 15)
	draw_circle(ac, 15, Color(0.15, 0.1, 0.05, 0.65))
	draw_circle(ac, 13.5, Color(0.88, 0.65, 0.18, 0.75))
	_draw_text_center(ac.x, ac.y + 3.5, "A", Color.white, 0.62)

	if has_bow:
		var bc = btn_rects["BOW"].position + Vector2(13, 13)
		draw_circle(bc, 13, Color(0.05, 0.12, 0.2, 0.65))
		draw_circle(bc, 11.5, Color(0.2, 0.62, 0.88, 0.75))
		_draw_text_center(bc.x, bc.y + 3.5, "B", Color.white, 0.62)

	if game_state == "PAUSE":
		draw_rect(Rect2(0, 0, 320, 180), Color(0.05, 0.05, 0.1, 0.82))
		_draw_text_center(160.0, 56.0, "GAME DIJEDA", Color(1.0, 0.85, 0.3), 0.78)
		_draw_btn(menu_rects["MAIN"], "LANJUT MAIN", Color(0.2, 0.65, 0.35))
		_draw_btn(menu_rects["NEW"], "ULANG BARU", Color(0.25, 0.45, 0.75))
		_draw_btn(menu_rects["BGM"], "BGM: ON" if bgm_enabled else "BGM: OFF", Color(0.55, 0.4, 0.2))
		_draw_btn(menu_rects["QUIT"], "KELUAR GAME", Color(0.65, 0.2, 0.25))
