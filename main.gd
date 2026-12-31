extends Node2D

const AREA := Vector2(800, 600)
const SPEED := 300.0

var player: AnimatedSprite2D
var star: Polygon2D
var label: Label
var enemies: Array = []
var score := 0
var best := 0
var over := false
var spawn_left := 1.0

func frames(a: String, b: String) -> SpriteFrames:
	var f := SpriteFrames.new()
	f.add_frame("default", load(a))
	f.add_frame("default", load(b))
	f.set_animation_speed("default", 6)
	return f

func sprite(a: String, b: String, s: float) -> AnimatedSprite2D:
	var n := AnimatedSprite2D.new()
	n.sprite_frames = frames(a, b)
	n.scale = Vector2(s, s)
	add_child(n)
	n.play()
	return n

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("1b2440"))
	star = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 10:
		var r := 20.0 if i % 2 == 0 else 9.0
		pts.append(Vector2.from_angle(TAU * i / 10.0 - PI / 2) * r)
	star.polygon = pts
	star.color = Color("ffd84a")
	add_child(star)
	player = sprite("res://art/playerGrey_walk1.png", "res://art/playerGrey_walk2.png", 0.45)
	label = Label.new()
	label.position = Vector2(16, 12)
	label.add_theme_font_size_override("font_size", 24)
	label.z_index = 10
	add_child(label)
	var music := AudioStreamPlayer.new()
	var song: AudioStreamOggVorbis = load("res://art/House_In_a_Forest_Loop.ogg")
	song.loop = true
	music.stream = song
	music.volume_db = -8
	add_child(music)
	music.play()
	restart()

func restart() -> void:
	for e in enemies:
		e.node.queue_free()
	enemies.clear()
	score = 0
	over = false
	spawn_left = 1.0
	player.position = AREA / 2
	move_star()
	update_label()

func move_star() -> void:
	star.position = Vector2(randf_range(40, AREA.x - 40), randf_range(70, AREA.y - 40))
	star.scale = Vector2.ZERO
	create_tween().tween_property(star, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func update_label() -> void:
	label.text = "Skor: %d   Terbaik: %d" % [score, best]
	if over:
		label.text += "\nKena! Tekan Enter untuk main lagi"

func spawn_enemy() -> void:
	var n := sprite("res://art/enemyFlyingAlt_1.png", "res://art/enemyFlyingAlt_2.png", 0.4)
	var left := randf() < 0.5
	n.position = Vector2(-40 if left else AREA.x + 40, randf_range(40, AREA.y - 40))
	var target := Vector2(AREA.x / 2, randf_range(60, AREA.y - 60))
	var vel := n.position.direction_to(target) * randf_range(120, 170 + score * 6)
	n.rotation = vel.angle()
	enemies.append({"node": n, "vel": vel})

func _process(delta: float) -> void:
	if over:
		if Input.is_action_just_pressed("ui_accept"):
			restart()
		return
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	dir.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	dir.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	dir = dir.limit_length(1.0)
	player.position = (player.position + dir * SPEED * delta).clamp(Vector2(30, 35), AREA - Vector2(30, 35))
	if dir.x != 0:
		player.flip_h = dir.x < 0
	star.rotation += delta * 2.0
	if player.position.distance_to(star.position) < 40:
		score += 1
		best = max(best, score)
		move_star()
		update_label()
	spawn_left -= delta
	if spawn_left <= 0:
		spawn_enemy()
		spawn_left = max(0.45, 1.3 - score * 0.04)
	for e in enemies.duplicate():
		e.node.position += e.vel * delta
		if player.position.distance_to(e.node.position) < 42:
			over = true
			update_label()
			var sfx := AudioStreamPlayer.new()
			sfx.stream = load("res://art/gameover.wav")
			add_child(sfx)
			sfx.finished.connect(sfx.queue_free)
			sfx.play()
			return
		if abs(e.node.position.x - AREA.x / 2) > 500 or abs(e.node.position.y - AREA.y / 2) > 400:
			e.node.queue_free()
			enemies.erase(e)
