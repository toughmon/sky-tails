class_name BeamUltimate
extends Ultimate
## 드래곤 브레스: 앞으로 뻗는 빔. 멀수록 넓어진다.

const DPS := 950.0

var _beam: ColorRect
var _power := 0.0
var _burn := 0.0


func _init() -> void:
	behind_foes = true


func _ready() -> void:
	_beam = ColorRect.new()
	_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/beam.gdshader")
	_beam.material = mat
	_beam.visible = false
	add_child(_beam)


func origin() -> Vector2:
	return battle.player.position + battle.player.hero.muzzle


static func half_width(distance: float) -> float:
	return 36.0 + distance * 0.22


func in_beam(at: Vector2, radius: float) -> bool:
	var o := origin()
	var d := o.y - at.y
	return d > -radius and absf(at.x - o.x) < half_width(maxf(d, 0.0)) + radius


func burns(at: Vector2) -> bool:
	return in_beam(at, 14.0)


## 불길에 닿은 적마다 불꽃을 튀긴다.
func _scorch() -> void:
	for e: Enemy in battle.foes:
		var at := e.aim_point() + Vector2(randf_range(-0.7, 0.7), randf_range(-0.5, 0.9)) * maxf(e.radius, 60.0 if e.is_boss else 0.0)
		if not e.dead and e.vulnerable and in_beam(at, 0.0):
			battle.fx.puff(Fx.BOOM[0], at, 40.0, 90.0, 0.16)


func tick(dt: float) -> void:
	if active():
		for e: Enemy in battle.foes.duplicate():
			if not e.dead and e.vulnerable:
				e.receive_beam(self, DPS * dt)
		_burn -= dt
		if _burn <= 0.0:
			_burn = 0.05
			_scorch()
	_power = move_toward(_power, 1.0 if active() and battle.player.breath_left > 0.18 else 0.0, dt * 6.5)
	_beam.visible = _power > 0.01
	if not _beam.visible:
		return
	var o := origin()
	var length := o.y + 90.0
	var width := half_width(length) * 2.0 * 1.12
	_beam.size = Vector2(width, length)
	_beam.position = o + Vector2(-width * 0.5, 10.0 - length)
	var m := _beam.material as ShaderMaterial
	m.set_shader_parameter("power", _power)
	m.set_shader_parameter("near", half_width(0.0) / half_width(length))
	m.set_shader_parameter("points", _beam.size / Pixel.SIZE)
