class_name EnemigoVanguardia
extends EnemigoBase
## Flanqueador Frontal: adelanta al jugador por los flancos y se coloca en formación
## en media luna frente a su campo de visión para ofrecer blancos visibles y disparar ráfagas.

const BALA := preload("res://escenas/proyectil.tscn")

@export var distancia_frontal: float = 24.0
@export var separacion_lateral: float = 9.0
@export var radio_flanqueo_lateral: float = 18.0
@export var dano_disparo: float = 8.0

var _tiempo_rumbo_fijo: float = 0.0
var _frente_fijado: Vector3 = Vector3.FORWARD
var _derecha_fijada: Vector3 = Vector3.RIGHT


func _init() -> void:
	vida_base = 20.0
	velocidad_base = 21.0
	dano_contacto = 8.0
	alcance_ataque = 34.0
	duracion_aviso = 0.65
	duracion_recuperacion = 1.25
	color_rol = Color("#38f9d7")
	escala_rol = Vector3(0.95, 0.85, 1.15)
	indice_senal = 3


func _ready() -> void:
	add_to_group("enemigos_vanguardia")
	super._ready()


func _procesar_aproximacion(distancia: float, delta: float) -> Vector3:
	_actualizar_orientacion_objetivo(delta)

	var indice_ranura := _obtener_indice_ranura()
	var desplazamiento_lateral := float(indice_ranura) * separacion_lateral
	var signo_flanco := 1.0 if indice_ranura >= 0 else -1.0

	var pos_jugador := objetivo.global_position
	var vector_hacia_enemigo := global_position - pos_jugador
	vector_hacia_enemigo.y = 0.0

	var alineacion_frontal := 0.0
	if vector_hacia_enemigo.length_squared() > 0.001:
		alineacion_frontal = vector_hacia_enemigo.normalized().dot(_frente_fijado)

	var adelantando := alineacion_frontal < 0.35

	# Si ya está delante del jugador, en rango y con línea de tiro limpia, prepara disparo
	if not adelantando and distancia <= alcance_ataque and _sin_cobertura(pos_jugador):
		if get_tree().get_node_count_in_group("ataque_anunciado") < 3:
			_iniciar_preparacion(_calcular_punto_intercepcion(0.22), true)
			return Vector3.ZERO

	var punto_destino: Vector3
	var mult_vel := 1.0

	if adelantando:
		# Rodea por un flanco para adelantar al jugador y entrar en su campo visual
		var offset_lateral := _derecha_fijada * (signo_flanco * radio_flanqueo_lateral + desplazamiento_lateral * 0.45)
		punto_destino = pos_jugador + (_frente_fijado * (distancia_frontal * 0.7)) + offset_lateral
		mult_vel = 1.45
	else:
		# Mantiene formación en media luna frente a la cámara del jugador
		var retroceso_arco := absf(float(indice_ranura)) * 2.2
		punto_destino = (
			pos_jugador
			+ (_frente_fijado * maxf(14.0, distancia_frontal - retroceso_arco))
			+ (_derecha_fijada * desplazamiento_lateral)
		)
		# Si el jugador usa propulsor, acelera para acompañar la formación
		if objetivo is CharacterBody3D and (objetivo as CharacterBody3D).velocity.length() > 30.0:
			mult_vel = 1.85

	punto_destino.y = pos_jugador.y

	var mov := _mover_hacia_punto(punto_destino, mult_vel)
	mov += _calcular_separacion_escuadron()

	# Cuando ya está en formación frente al jugador, siempre mira hacia él
	if not adelantando:
		var dir_al_jugador := pos_jugador - global_position
		if dir_al_jugador.length_squared() > 0.001:
			_orientar(dir_al_jugador.normalized())

	return mov


func _procesar_preparacion(_delta: float) -> Vector3:
	# Sigue apuntando hacia el jugador durante el aviso visual
	if is_instance_valid(objetivo):
		var punto_pred := _calcular_punto_intercepcion(0.20)
		var dir := global_position.direction_to(punto_pred)
		if not dir.is_zero_approx():
			_direccion = dir
			_orientar(_direccion)

	var prog := 1.0 - maxf(0.0, _restante) / maxf(duracion_aviso, 0.01)
	if is_instance_valid(_senal):
		_senal.preparacion(prog)

	if _restante <= 0.0:
		_disparar()
		_finalizar_ataque()
	return Vector3.ZERO


func _disparar() -> void:
	var escena := get_tree().current_scene as Node3D
	if escena == null or BALA == null:
		return
	var bala := BALA.instantiate() as Proyectil
	if bala == null:
		return
	bala.hostil = true
	bala.velocidad = 36.0
	bala.vida_maxima = 2.0
	bala.configurar(_direccion, dano_disparo)
	escena.add_child(bala)
	bala.global_position = global_position + _direccion * 1.6


func _actualizar_orientacion_objetivo(delta: float) -> void:
	_tiempo_rumbo_fijo -= delta
	if _tiempo_rumbo_fijo > 0.0:
		return
	_tiempo_rumbo_fijo = 0.45

	var cam := get_viewport().get_camera_3d()
	var frente := Vector3.FORWARD
	if is_instance_valid(cam):
		frente = -cam.global_transform.basis.z
	elif is_instance_valid(objetivo):
		frente = -objetivo.global_transform.basis.z

	frente.y = 0.0
	if frente.length_squared() > 0.001:
		_frente_fijado = frente.normalized()
		_derecha_fijada = _frente_fijado.cross(Vector3.UP).normalized()


func _obtener_indice_ranura() -> int:
	var escuadron := get_tree().get_nodes_in_group("enemigos_vanguardia")
	var validos: Array[Node] = []
	for n in escuadron:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			validos.append(n)

	var pos_lista := validos.find(self)
	if pos_lista <= 0:
		return 0
	var magnitud := int(ceil(float(pos_lista) / 2.0))
	var signo := 1 if (pos_lista % 2 == 1) else -1
	return magnitud * signo


func _calcular_separacion_escuadron() -> Vector3:
	var empuje := Vector3.ZERO
	for otro in get_tree().get_nodes_in_group("enemigos_vanguardia"):
		if otro == self or not is_instance_valid(otro) or not (otro is Node3D):
			continue
		var diff := global_position - (otro as Node3D).global_position
		diff.y = 0.0
		var dist := diff.length()
		if dist > 0.001 and dist < 6.0:
			empuje += diff.normalized() * ((6.0 - dist) * 3.0)
	return empuje
