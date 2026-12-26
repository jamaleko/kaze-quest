extends Node2D

# Status Pemain
var player_pos := Vector2(160, 90)
var player_dir := Vector2.DOWN
var player_speed := 65.0
var player_hp := 5
var max_hp := 5
var invuln_timer := 0.0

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
	Rect2(80, 48, 32, 32),     # Batu Rintangan 1
	Rect2(208, 100, 32, 32)    # Batu Rintangan 2
]

# Input Tombol Virtual
var touch_dir := Vector2.ZERO
var btn_rects := {}

func _ready():
	_spawn_enemies()
	_setup_virtual_controls()

func _spawn_enemies():
	enemies.clear()
	enemies.append({"pos": Vector2(60, 40), "hp": 2, "hit_timer": 0.0})
	enemies.append({"pos": Vector2(260, 50), "hp": 2, "hit_timer": 0.0})
	enemies.append({"pos": Vector2(240, 140), "hp": 2, "hit_timer": 0.0})

func _setup_virtual_controls():
	# Area tombol sentuh di layar 320x180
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
		var e_rect = Rect2(e["pos"] - Vector2(6, 6), Vector2(12, 12))
		if sword_box.intersects(e_rect):
			e["hp"] -= 1
			e["hit_timer"] = 0.2
			# Efek knockback musuh
			e["pos"] += player_dir * 14.0
			if e["hp"] <= 0:
				enemies.remove(i)

func _get_sword_rect() -> Rect2:
	var offset = player_dir * 12.0
	return Rect2(player_pos + offset - Vector2(7, 7), Vector2(14, 14))

func _process(delta):
	# Input Keyboard (untuk tes di emulator/PC) + Touch Layar
	var move = touch_dir
	if Input.is_action_pressed("ui_up"): move.y -= 1
	if Input.is_action_pressed("ui_down"): move.y += 1
	if Input.is_action_pressed("ui_left"): move.x -= 1
	if Input.is_action_pressed("ui_right"): move.x += 1
	if Input.is_action_just_pressed("ui_accept") and attack_timer <= 0:
		_trigger_attack()

	if move.length() > 0:
		move = move.normalized()
		player_dir = move
		var next_pos = player_pos + move * player_speed * delta
		if not _collides_wall(next_pos):
			player_pos = next_pos

	if attack_timer > 0:
		attack_timer -= delta
	if invuln_timer > 0:
		invuln_timer -= delta

	# Update AI Musuh sederhana (mengejar pemain)
	for e in enemies:
		if e["hit_timer"] > 0:
			e["hit_timer"] -= delta
			continue
		var to_player = (player_pos - e["pos"]).normalized()
		var next_e = e["pos"] + to_player * 24.0 * delta
		if not _collides_wall(next_e):
			e["pos"] = next_e
		
		# Cek tabrakan musuh ke pemain
		if e["pos"].distance_to(player_pos) < 10.0 and invuln_timer <= 0:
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
	# 1. Gambar Dinding & Batu (Cokelat Bata)
	for w in walls:
		draw_rect(w, Color(0.45, 0.32, 0.18))

	# 2. Gambar Musuh Slime
	for e in enemies:
		var col = Color(1, 1, 1) if e["hit_timer"] > 0 else Color(0.85, 0.2, 0.25)
		draw_rect(Rect2(e["pos"] - Vector2(6, 6), Vector2(12, 12)), col)

	# 3. Gambar Pemain (Heroine)
	var p_col = Color(1, 1, 1, 0.5) if invuln_timer > 0 else Color(0.2, 0.55, 0.95)
	draw_rect(Rect2(player_pos - Vector2(6, 6), Vector2(12, 12)), p_col)

	# 4. Gambar Tebasan Pedang
	if attack_timer > 0:
		draw_rect(_get_sword_rect(), Color(1.0, 0.9, 0.2))

	# 5. Gambar HUD Nyawa (Hati di Kiri Atas)
	for i in range(max_hp):
		var h_col = Color(0.95, 0.15, 0.2) if i < player_hp else Color(0.2, 0.2, 0.2)
		draw_rect(Rect2(20 + i * 10, 4, 7, 7), h_col)

	# 6. Gambar Tombol Virtual D-Pad & Pedang
	for key in btn_rects:
		var b_col = Color(0.9, 0.7, 0.2, 0.45) if key == "ATK" else Color(1, 1, 1, 0.3)
		draw_rect(btn_rects[key], b_col)
