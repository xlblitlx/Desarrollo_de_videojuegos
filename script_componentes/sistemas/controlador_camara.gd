class_name ControladorCamara
extends Node3D

@export var mouse_sensitivity_base: float = 0.003
@export var fov_base: float = 75.0
@export var velocidad_flechas_grados: float = 60.0

@export_group("Sensacion de Propulsor")
@export var retroceso_propulsor: float = 2.6
@export var elevacion_propulsor: float = 0.4
@export var vibracion_propulsor: float = 0.008
@export var suavizado_camara: float = 7.5

@export_group("Limites de Inclinacion")
@export var limite_mirar_abajo: float = 75.0
@export var limite_mirar_arriba: float = 60.0

@onready var _camara: Camera3D = find_child("Camera3D", true, false) as Camera3D
@onready var _brazo: SpringArm3D = find_child("SpringArm3D", true, false) as SpringArm3D

var _jugador: Jugador = null
var _mouse_sensitivity_actual: float = 0.003
var _velocidad_flechas_actual: float = 115.0
var _pos_camara_inicial: Vector3 = Vector3.ZERO
var _spring_length_inicial: float = 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_jugador = get_parent() as Jugador

	if is_instance_valid(_brazo):
		_spring_length_inicial = _brazo.spring_length
	elif is_instance_valid(_camara):
		_pos_camara_inicial = _camara.position

	_sincronizar_con_configuracion()
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg != null and cfg.has_signal("configuracion_cambiada"):
		cfg.configuracion_cambiada.connect(_sincronizar_con_configuracion)


func _sincronizar_con_configuracion() -> void:
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg != null:
		fov_base = cfg.fov_camara
		_mouse_sensitivity_actual = mouse_sensitivity_base * cfg.sensibilidad_camara
		_velocidad_flechas_actual = velocidad_flechas_grados * cfg.sensibilidad_camara
	else:
		_mouse_sensitivity_actual = mouse_sensitivity_base
		_velocidad_flechas_actual = velocidad_flechas_grados

	if is_instance_valid(_camara):
		_camara.fov = fov_base


func _process(delta: float) -> void:
	if _camara == null or not is_instance_valid(_jugador):
		return

	_procesar_rotacion_flechas(delta)

	if not is_equal_approx(_camara.fov, fov_base):
		_camara.fov = fov_base

	var propulsando := _jugador.propulsor_activo and not _jugador.propulsor_agotado
	var extra_z := retroceso_propulsor if propulsando else 0.0
	var extra_y := elevacion_propulsor if propulsando else 0.0

	if is_instance_valid(_brazo):
		_brazo.spring_length = lerpf(
			_brazo.spring_length,
			_spring_length_inicial + extra_z,
			clampf(suavizado_camara * delta, 0.0, 1.0)
		)
	else:
		var destino := _pos_camara_inicial + Vector3(0.0, extra_y, extra_z)
		_camara.position = _camara.position.lerp(destino, clampf(suavizado_camara * delta, 0.0, 1.0))

	if propulsando and vibracion_propulsor > 0.0:
		var t := Time.get_ticks_msec() * 0.035
		_camara.h_offset = lerpf(_camara.h_offset, sin(t) * vibracion_propulsor, 10.0 * delta)
		_camara.v_offset = lerpf(_camara.v_offset, cos(t * 1.3) * vibracion_propulsor, 10.0 * delta)
	else:
		_camara.h_offset = lerpf(_camara.h_offset, 0.0, 10.0 * delta)
		_camara.v_offset = lerpf(_camara.v_offset, 0.0, 10.0 * delta)


func _procesar_rotacion_flechas(delta: float) -> void:
	var giro_h := 0.0
	if Input.is_key_pressed(KEY_LEFT):
		giro_h += 1.0
	if Input.is_key_pressed(KEY_RIGHT):
		giro_h -= 1.0

	var giro_v := 0.0
	if Input.is_key_pressed(KEY_UP):
		giro_v += 1.0
	if Input.is_key_pressed(KEY_DOWN):
		giro_v -= 1.0

	if giro_h == 0.0 and giro_v == 0.0:
		return

	var paso := deg_to_rad(_velocidad_flechas_actual) * delta
	if giro_h != 0.0:
		get_parent().rotate_y(giro_h * paso)
	if giro_v != 0.0:
		rotate_x(giro_v * paso)
		rotation.x = clamp(rotation.x, deg_to_rad(-limite_mirar_abajo), deg_to_rad(limite_mirar_arriba))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		get_parent().rotate_y(-event.relative.x * _mouse_sensitivity_actual)
		rotate_x(-event.relative.y * _mouse_sensitivity_actual)
		rotation.x = clamp(rotation.x, deg_to_rad(-45.0), deg_to_rad(30.0))
