class_name ControlDisparo
extends Node3D
## Busca el enemigo según la prioridad táctica elegida o el más cercano en automático.

signal disparo_realizado(destino: Node3D)
signal prioridad_cambiada(nombre_modo: String, color_modo: Color)

enum PrioridadObjetivo {
	AUTOMATICO,
	JEFE,
	AMARILLO,
	AZUL,
	ROJO,
	MORADO
}

const INFO_PRIORIDADES := {
	PrioridadObjetivo.AUTOMATICO: { "nombre": "AUTO (MÁS CERCANO)", "color": Color("#cbd8e0") },
	PrioridadObjetivo.JEFE:       { "nombre": "JEFE (DORADO)",       "color": Color("#ffd166") },
	PrioridadObjetivo.AMARILLO:   { "nombre": "AMARILLO (EMBESTIDA)","color": Color("#ff9f1c") },
	PrioridadObjetivo.AZUL:       { "nombre": "AZUL (VANGUARDIA)",   "color": Color("#38f9d7") },
	PrioridadObjetivo.ROJO:       { "nombre": "ROJO (PERSEGUIDOR)",  "color": Color("#f0607e") },
	PrioridadObjetivo.MORADO:     { "nombre": "MORADO (ARTILLERO)",  "color": Color("#be94ff") },
}

@export var jugador: CharacterBody3D
@export var contenedor_proyectiles: Node3D
@export var escena_proyectil: PackedScene = preload("res://escenas/proyectil.tscn")
@export var intervalo: float = 0.85
@export var alcance: float = 30.0
@export var dano: float = 5.0
@export var altura_salida: float = 0.2
@export var cantidad_proyectiles: int = 1
@export var angulo_abanico_grados: float = 12.0
@export var prioridad_actual: PrioridadObjetivo = PrioridadObjetivo.AUTOMATICO

var _espera: float = 0.0
var _objetivo_fijado: Node3D = null
var _marcador_prioridad: Label3D = null
var _capa_hud: CanvasLayer = null
var _etiqueta_prioridad: Label = null
var _indicador_color: ColorRect = null


func _ready() -> void:
	if jugador == null:
		jugador = get_parent() as CharacterBody3D
	if contenedor_proyectiles == null:
		contenedor_proyectiles = get_tree().current_scene
	_crear_marcador_unico()
	_crear_hud_prioridad()


func _crear_marcador_unico() -> void:
	_marcador_prioridad = Label3D.new()
	_marcador_prioridad.text = "▼ OBJETIVO ▼"
	_marcador_prioridad.font_size = 26
	_marcador_prioridad.outline_size = 8
	_marcador_prioridad.outline_modulate = Color(0.0, 0.0, 0.0, 1.0)
	_marcador_prioridad.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_marcador_prioridad.shaded = false
	_marcador_prioridad.fixed_size = true
	_marcador_prioridad.pixel_size = 0.0014
	_marcador_prioridad.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marcador_prioridad.no_depth_test = true
	_marcador_prioridad.visible = false
	if contenedor_proyectiles:
		contenedor_proyectiles.add_child.call_deferred(_marcador_prioridad)


func _crear_hud_prioridad() -> void:
	_capa_hud = CanvasLayer.new()
	_capa_hud.layer = 9
	add_child(_capa_hud)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = 22.0
	panel.offset_right = 335.0
	panel.offset_top = -172.0
	panel.offset_bottom = -132.0

	var caja := StyleBoxFlat.new()
	caja.bg_color = Color("#0c1a28e0")
	caja.border_color = Color("#395267")
	caja.set_border_width_all(1)
	caja.set_corner_radius_all(8)
	caja.content_margin_left = 12
	caja.content_margin_right = 12
	caja.content_margin_top = 6
	caja.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", caja)
	_capa_hud.add_child(panel)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	panel.add_child(fila)

	_indicador_color = ColorRect.new()
	_indicador_color.custom_minimum_size = Vector2(10.0, 18.0)
	fila.add_child(_indicador_color)

	_etiqueta_prioridad = Label.new()
	_etiqueta_prioridad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_etiqueta_prioridad.add_theme_font_size_override("font_size", 12)
	fila.add_child(_etiqueta_prioridad)

	var btn := Button.new()
	btn.text = "[Q]"
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 11)
	btn.pressed.connect(ciclar_prioridad)
	fila.add_child(btn)

	_actualizar_hud_prioridad()


func _actualizar_hud_prioridad() -> void:
	var info: Dictionary = INFO_PRIORIDADES[prioridad_actual]
	var nombre: String = info["nombre"]
	var col: Color = info["color"]
	if _etiqueta_prioridad:
		_etiqueta_prioridad.text = "OBJETIVO: " + nombre
		_etiqueta_prioridad.modulate = col
	if _indicador_color:
		_indicador_color.color = col
	prioridad_cambiada.emit(nombre, col)


func ciclar_prioridad() -> void:
	prioridad_actual = ((prioridad_actual + 1) % INFO_PRIORIDADES.size()) as PrioridadObjetivo
	_actualizar_hud_prioridad()


func establecer_prioridad(nueva_prioridad: PrioridadObjetivo) -> void:
	prioridad_actual = nueva_prioridad
	_actualizar_hud_prioridad()


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_alternar_fijado_asteroide()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Q or event.keycode == KEY_TAB:
			ciclar_prioridad()


func _physics_process(delta: float) -> void:
	if jugador == null or contenedor_proyectiles == null or escena_proyectil == null:
		return

	var objetivo := _encontrar_objetivo()
	_actualizar_marcador(objetivo)

	_espera = maxf(0.0, _espera - delta)
	if _espera > 0.0 or objetivo == null:
		return

	_disparar(objetivo)
	_espera = maxf(intervalo, 0.05)


func _actualizar_marcador(objetivo: Node3D) -> void:
	if _marcador_prioridad == null:
		return

	var es_especial := is_instance_valid(objetivo) and objetivo.is_in_group("asteroides_objetivo")
	var es_fijado_manual := is_instance_valid(_objetivo_fijado) and objetivo == _objetivo_fijado
	var es_prioritario_enemigo := is_instance_valid(objetivo) and prioridad_actual != PrioridadObjetivo.AUTOMATICO and _coincide_con_prioridad(objetivo, prioridad_actual)

	if es_especial or es_fijado_manual:
		_marcador_prioridad.visible = true
		var radio_visual := maxf(objetivo.scale.y, 1.5)
		var flotacion := sin(Time.get_ticks_msec() * 0.008) * 0.5
		_marcador_prioridad.global_position = objetivo.global_position + Vector3.UP * (radio_visual * 1.35 + flotacion)

		if "tipo" in objetivo:
			match objetivo.tipo:
				Asteroide.TipoAsteroide.VOLATIL:
					_marcador_prioridad.text = "▼ DETONAR ▼"
					_marcador_prioridad.modulate = Color(1.0, 0.95, 0.3)
				Asteroide.TipoAsteroide.MINERAL:
					_marcador_prioridad.text = "▼ MINERAL ▼"
					_marcador_prioridad.modulate = Color(0.35, 1.0, 0.85)
				_:
					_marcador_prioridad.text = "▼ CURACIÓN ▼"
					_marcador_prioridad.modulate = Color(0.45, 1.0, 0.55)
	elif es_prioritario_enemigo:
		_marcador_prioridad.visible = true
		var altura := 2.8 if objetivo.is_in_group("jefe") else 1.75
		var flotacion := sin(Time.get_ticks_msec() * 0.008) * 0.35
		_marcador_prioridad.global_position = objetivo.global_position + Vector3.UP * (altura + flotacion)
		_marcador_prioridad.text = "▼ PRIORIDAD ▼"
		_marcador_prioridad.modulate = INFO_PRIORIDADES[prioridad_actual]["color"]
	else:
		_marcador_prioridad.visible = false


func _encontrar_objetivo() -> Node3D:
	# 1. Prioridad absoluta: asteroide fijado manualmente con clic derecho
	if is_instance_valid(_objetivo_fijado) and not _objetivo_fijado.is_queued_for_deletion():
		if jugador.global_position.distance_squared_to(_objetivo_fijado.global_position) <= (alcance * 1.4) * (alcance * 1.4):
			return _objetivo_fijado
	_objetivo_fijado = null

	# 2. Enemigo del color/tipo priorizado (si no está en AUTOMATICO)
	if prioridad_actual != PrioridadObjetivo.AUTOMATICO:
		var prioritario := _buscar_enemigo_por_prioridad(prioridad_actual)
		if prioritario != null:
			return prioritario

	# 3. Respaldo: enemigo más cercano dentro de alcance
	var enemigo := _buscar_mas_cercano("enemigos")
	if enemigo != null:
		return enemigo

	# 4. Asteroides rojos o dorados
	var especial := _buscar_mas_cercano("asteroides_objetivo")
	if especial != null:
		return especial

	# 5. Asteroides grises
	return _buscar_mas_cercano("asteroides_comunes")


func _buscar_enemigo_por_prioridad(modo: PrioridadObjetivo) -> Node3D:
	var mejor: Node3D = null
	var distancia_minima := alcance * alcance

	for nodo in get_tree().get_nodes_in_group("enemigos"):
		if not nodo is Node3D or nodo.is_queued_for_deletion():
			continue
		var candidato := nodo as Node3D
		if not _coincide_con_prioridad(candidato, modo):
			continue
		var distancia := jugador.global_position.distance_squared_to(candidato.global_position)
		if distancia < distancia_minima:
			mejor = candidato
			distancia_minima = distancia

	return mejor


func _coincide_con_prioridad(enemigo: Node3D, modo: PrioridadObjetivo) -> bool:
	match modo:
		PrioridadObjetivo.JEFE:
			return enemigo.is_in_group("jefe") or enemigo is JefeOrbital
		PrioridadObjetivo.AMARILLO:
			return _clasificar_color_enemigo(enemigo) == PrioridadObjetivo.AMARILLO
		PrioridadObjetivo.AZUL:
			return _clasificar_color_enemigo(enemigo) == PrioridadObjetivo.AZUL
		PrioridadObjetivo.ROJO:
			return _clasificar_color_enemigo(enemigo) == PrioridadObjetivo.ROJO
		PrioridadObjetivo.MORADO:
			return _clasificar_color_enemigo(enemigo) == PrioridadObjetivo.MORADO
	return false


func _clasificar_color_enemigo(enemigo: Node3D) -> PrioridadObjetivo:
	if enemigo.is_in_group("jefe") or enemigo is JefeOrbital:
		return PrioridadObjetivo.JEFE

	# Identificación por índice de señal o por tono RGB de color_rol
	if "indice_senal" in enemigo:
		match int(enemigo.get("indice_senal")):
			0: return PrioridadObjetivo.ROJO     # Perseguidor
			1: return PrioridadObjetivo.AMARILLO # Embestidor
			2: return PrioridadObjetivo.AZUL     # Vanguardia
			3: return PrioridadObjetivo.MORADO   # Artillero

	if "color_rol" in enemigo:
		var c: Color = enemigo.get("color_rol")
		if c.g > 0.75 and c.b > 0.70:
			return PrioridadObjetivo.AZUL
		if c.r > 0.75 and c.g > 0.45 and c.b < 0.40:
			return PrioridadObjetivo.AMARILLO
		if c.b > 0.70 and c.r > 0.55:
			return PrioridadObjetivo.MORADO
		return PrioridadObjetivo.ROJO

	return PrioridadObjetivo.AUTOMATICO


func _buscar_mas_cercano(grupo: String) -> Node3D:
	var objetivo: Node3D = null
	var distancia_minima := alcance * alcance

	for nodo in get_tree().get_nodes_in_group(grupo):
		if not nodo is Node3D or nodo.is_queued_for_deletion():
			continue
		var candidato := nodo as Node3D
		var distancia := jugador.global_position.distance_squared_to(candidato.global_position)
		if distancia < distancia_minima:
			objetivo = candidato
			distancia_minima = distancia

	return objetivo


func _alternar_fijado_asteroide() -> void:
	var anterior := _objetivo_fijado
	_objetivo_fijado = null

	var candidato := _buscar_asteroide_en_mira()
	if candidato != null and candidato != anterior:
		_objetivo_fijado = candidato


func _buscar_asteroide_en_mira() -> Node3D:
	var cam := get_viewport().get_camera_3d()
	if cam == null or jugador == null:
		return null

	var centro_pantalla := get_viewport().get_visible_rect().size * 0.5
	var mejor: Node3D = null
	var menor_dist_mira: float = 160.0
	var rango_max_sq := (alcance * 1.4) * (alcance * 1.4)

	var candidatos: Array[Node] = []
	candidatos.append_array(get_tree().get_nodes_in_group("asteroides_objetivo"))
	candidatos.append_array(get_tree().get_nodes_in_group("asteroides_comunes"))

	for nodo in candidatos:
		var ast := nodo as Node3D
		if not is_instance_valid(ast) or ast.is_queued_for_deletion():
			continue
		if cam.is_position_behind(ast.global_position):
			continue
		if jugador.global_position.distance_squared_to(ast.global_position) > rango_max_sq:
			continue

		var dist_mira := cam.unproject_position(ast.global_position).distance_to(centro_pantalla)
		if dist_mira < menor_dist_mira:
			menor_dist_mira = dist_mira
			mejor = ast

	return mejor


func _disparar(destino: Node3D) -> void:
	var origen := jugador.global_position + Vector3.UP * altura_salida
	var dir_base := (destino.global_position - origen).normalized()
	if dir_base == Vector3.ZERO:
		return

	var total := maxi(1, cantidad_proyectiles)
	var paso_rad := deg_to_rad(angulo_abanico_grados)
	var angulo_inicial := -paso_rad * float(total - 1) * 0.5

	for i in range(total):
		var proyectil := escena_proyectil.instantiate() as Proyectil
		if proyectil == null:
			continue

		var rotacion := angulo_inicial + paso_rad * float(i)
		var dir_final := dir_base.rotated(Vector3.UP, rotacion).normalized()

		proyectil.configurar(dir_final, dano)
		contenedor_proyectiles.add_child(proyectil)
		proyectil.global_position = origen + dir_final * 1.4

	disparo_realizado.emit(destino)
