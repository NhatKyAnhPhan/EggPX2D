extends Node2D

## Một con quái trong màn phiêu lưu. Vẽ sprite ghép lớp + thanh máu.

const Art = preload("res://scripts/gen/art.gd")

var data: Dictionary
var hp: float
var max_hp: float
var dmg: float
var speed: float
var attack_cd := 1.2
var attack_timer := 0.8
var sprite: Sprite2D
var scale_mult := 4.0
var is_boss := false
var dead := false

var _bob := 0.0
var _flash := 0.0


func setup(d: Dictionary, p_scale: float, p_hp: float, p_dmg: float, p_speed: float, boss: bool) -> void:
	data = d
	scale_mult = p_scale
	max_hp = p_hp
	hp = p_hp
	dmg = p_dmg
	speed = p_speed
	is_boss = boss

	sprite = Sprite2D.new()
	sprite.texture = Art.monster_texture(d)
	sprite.centered = true
	sprite.offset = Vector2(0, -16)
	sprite.scale = Vector2(scale_mult, scale_mult)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)

	_bob = randf() * TAU
	attack_timer = randf_range(0.6, 1.2)
	z_index = 1
	queue_redraw()


func center_point() -> Vector2:
	return position + Vector2(0, -32.0 * scale_mult)


func _process(delta: float) -> void:
	if dead:
		return
	_bob += delta * 5.0
	if sprite != null:
		sprite.position.y = sin(_bob) * 2.0
		if _flash > 0.0:
			_flash -= delta
			if _flash <= 0.0:
				sprite.modulate = Color.WHITE
	queue_redraw()


func hit(amount: float) -> void:
	if dead:
		return
	hp -= amount
	_flash = 0.1
	if sprite != null:
		sprite.modulate = Color(2.2, 2.2, 2.2)
	if hp <= 0.0:
		hp = 0.0
		dead = true
	queue_redraw()


func _draw() -> void:
	if dead:
		return
	var top := -32.0 * scale_mult - 12.0
	var w := 56.0 if is_boss else 40.0
	draw_rect(Rect2(-w * 0.5 - 1.0, top - 1.0, w + 2.0, 7.0), Color(0, 0, 0, 0.65))
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	var col := Color("#6ee7a8")
	if ratio <= 0.25:
		col = Color("#ff6b6b")
	elif ratio <= 0.5:
		col = Color("#ffc93c")
	draw_rect(Rect2(-w * 0.5, top, w * ratio, 5.0), col)
	if is_boss:
		draw_rect(Rect2(-w * 0.5, top - 6.0, w, 3.0), Color("#c46bff"))
