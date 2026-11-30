class_name GuiaTactica
extends CanvasLayer
## Códice espacial interactivo con pestañas para consultar planetas, enemigos y asteroides/recursos.

signal guia_cerrada

@export var abrir_con_escape: bool = false
@export var pausar_juego_al_abrir: bool = false

const COLOR_FONDO := Color(0.02, 0.05, 0.09, 0.82)
const COLOR_PANEL := Color("#0c1a28f5")
const COLOR_TARJETA := Color("#122436")
const COLOR_BORDE := Color("#395267")
const COLOR_CIAN := Color("#5ce6f5")
const COLOR_AMBAR := Color("#f5be6b")
const COLOR_VERDE := Color("#52b788")
const COLOR_ROJO := Color("#f0607e")
const COLOR_LAVANDA := Color("#be94ff")
const COLOR_TEXTO := Color("#e8f1f5")
const COLOR_SUBTEXTO := Color("#9fb3c8")

var _fondo: ColorRect
var _contenedor_tarjetas: VBoxContainer
var _botones_pestana: Array[Button] = []
var _pestana_actual: int = 0


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_meta("ignorar_escala_hud", true)
	_construir_ui()
	_seleccionar_pestana(0)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		cerrar()
		get_viewport().set_input_as_handled()


func abrir() -> void:
	_seleccionar_pestana(0)
	visible = true
	if pausar_juego_al_abrir:
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func cerrar() -> void:
	visible = false
	if pausar_juego_al_abrir:
		get_tree().paused = false
	guia_cerrada.emit()


func _construir_ui() -> void:
	_fondo = ColorRect.new()
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.color = COLOR_FONDO
	add_child(_fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.add_child(centro)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640.0, 480.0)
	panel.add_theme_stylebox_override("panel", _crear_caja(COLOR_PANEL, COLOR_BORDE, 1, 12, 24, 20))
	centro.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	# Cabecera
	var titulo := Label.new()
	titulo.text = "BASE DE DATOS TÁCTICA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 20)
	titulo.modulate = COLOR_CIAN
	vbox.add_child(titulo)

	# Barra de pestañas
	var fila_tabs := HBoxContainer.new()
	fila_tabs.add_theme_constant_override("separation", 8)
	vbox.add_child(fila_tabs)

	var nombres_tabs := ["🪐 PLANETAS", "👾 ENEMIGOS", "☄️ ASTEROIDES Y XP"]
	for i in nombres_tabs.size():
		var btn_tab := Button.new()
		btn_tab.text = nombres_tabs[i]
		btn_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_tab.custom_minimum_size = Vector2(0.0, 36.0)
		btn_tab.add_theme_font_size_override("font_size", 13)
		btn_tab.pressed.connect(_seleccionar_pestana.bind(i))
		fila_tabs.add_child(btn_tab)
		_botones_pestana.append(btn_tab)

	# Área con scroll para las fichas de información
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_contenedor_tarjetas = VBoxContainer.new()
	_contenedor_tarjetas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenedor_tarjetas.add_theme_constant_override("separation", 10)
	scroll.add_child(_contenedor_tarjetas)

	# Botón cerrar
	var btn_cerrar := Button.new()
	btn_cerrar.text = "Cerrar Guía"
	btn_cerrar.custom_minimum_size = Vector2(200.0, 38.0)
	btn_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_cerrar.add_theme_font_size_override("font_size", 14)
	btn_cerrar.add_theme_color_override("font_color", COLOR_TEXTO)
	btn_cerrar.add_theme_stylebox_override("normal", _crear_caja(Color("#193148"), COLOR_CIAN, 1, 8, 16, 6))
	btn_cerrar.add_theme_stylebox_override("hover", _crear_caja(Color("#234463"), COLOR_CIAN, 1, 8, 16, 6))
	btn_cerrar.pressed.connect(cerrar)
	vbox.add_child(btn_cerrar)


func _seleccionar_pestana(indice: int) -> void:
	_pestana_actual = indice

	for i in _botones_pestana.size():
		var activo := (i == indice)
		var btn := _botones_pestana[i]
		btn.add_theme_color_override("font_color", Color.WHITE if activo else COLOR_SUBTEXTO)
		btn.add_theme_stylebox_override(
			"normal",
			_crear_caja(Color("#1b3b57") if activo else COLOR_TARJETA, COLOR_CIAN if activo else COLOR_BORDE, 1, 8, 10, 6)
		)
		btn.add_theme_stylebox_override("hover", _crear_caja(Color("#234869"), COLOR_CIAN, 1, 8, 10, 6))

	for hijo in _contenedor_tarjetas.get_children():
		hijo.queue_free()

	match indice:
		0:
			_cargar_ficha_planetas()
		1:
			_cargar_ficha_enemigos()
		2:
			_cargar_ficha_asteroides_y_recursos()


func _cargar_ficha_planetas() -> void:
	_agregar_ficha(
		"PLANETA ESTÁNDAR",
		"Recarga equilibrada (1.0x)",
		"Zona orbital segura. Recarga el propulsor de tu nave a velocidad normal mientras orbitas dentro de su atmósfera. Cada planeta tiene reserva limitada: si se agota, busca otro.",
		COLOR_CIAN
	)
	_agregar_ficha(
		"PLANETA ENERGÉTICO",
		"Recarga rápida (1.8x)",
		"Ideal para reabastecer el propulsor en segundos durante combates intensos o antes de cruzar largas distancias en el espacio abierto.",
		COLOR_AMBAR
	)
	_agregar_ficha(
		"PLANETA BIOLÓGICO",
		"Reparación de casco (+2.5 HP/s) + Recarga",
		"Su atmósfera regenerativa repara automáticamente los daños estructurales de tu nave (elimina el humo de avería) además de recargar energía.",
		COLOR_VERDE
	)
	_agregar_ficha(
		"ESPACIO ABIERTO Y VACÍO MORTAL",
		"Consumo activo · Peligro sin energía",
		"Fuera de una órbita tu escudo consume propulsor para viajar. Si llegas al 0% en el espacio abierto, el soporte vital falla y perderás casco rápidamente.",
		COLOR_ROJO
	)


func _cargar_ficha_enemigos() -> void:
	_agregar_ficha(
		"PERSEGUIDOR (Caza Directa)",
		"Casco: 18 HP · Velocidad Alta · Golpe cercano",
		"Te persigue directamente sin importar hacia dónde gires. Presiona constantemente tu órbita para obligarte a mantenerte en movimiento.",
		COLOR_ROJO
	)
	_agregar_ficha(
		"EMBESTIDOR (Interceptor)",
		"Casco: 36 HP · Muy resistente · Embestida lineal",
		"Predice tu trayectoria para adelantarse y cortarte el paso. Muestra una línea láser antes de lanzarse imparable; esquiva lateralmente justo antes del impacto.",
		COLOR_AMBAR
	)
	_agregar_ficha(
		"ARTILLERO (Flanqueador)",
		"Casco: 24 HP · Ataque a distancia · Bloqueador",
		"Rodea tu posición en pinza para dispararte proyectiles. Si detecta que tienes menos del 40% de energía, intentará bloquear tu ruta hacia el planeta más cercano.",
		COLOR_LAVANDA
	)
	_agregar_ficha(
		"VANGUARDIA (Flanqueador Frontal)",
		"Casco: 20 HP · Formación en arco · Fuego frontal",
		"Acelera por los flancos para adelantarte y colocarse en formación frente a tu cámara. Mantienen distancia de tiro frontal, ofreciéndote blancos claros para disparar.",
		COLOR_CIAN
	)


func _cargar_ficha_asteroides_y_recursos() -> void:
	_agregar_ficha(
		"ASTEROIDES COMUNES Y ROCOSOS",
		"Obstáculo físico · Cobertura táctica",
		"Desvían tu trayectoria al chocar y bloquean la línea de visión de los enemigos. Úsalos como escudo para cortar el apuntado de Embestidores y Artilleros.",
		COLOR_SUBTEXTO
	)
	_agregar_ficha(
		"ASTEROIDES DE RECURSOS / MINERALES",
		"Destructibles · Sueltan energía o botín",
		"Al destruirlos con tus disparos liberan recursos útiles en el espacio para mantenerte operativo sin depender únicamente de los planetas.",
		COLOR_AMBAR
	)
	_agregar_ficha(
		"CRISTALES DE EXPERIENCIA (XP)",
		"Botín magnético · Subida de nivel",
		"Diamantes verdes que aparecen al eliminar enemigos. Al acercarte son atraídos por el imán de tu nave para subir de nivel y desbloquear mejoras.",
		Color("#2ef29b")
	)


func _agregar_ficha(titulo_item: String, subtitulo_item: String, descripcion: String, color_acento: Color) -> void:
	var tarjeta := PanelContainer.new()
	tarjeta.add_theme_stylebox_override("panel", _crear_caja(COLOR_TARJETA, color_acento, 1, 8, 14, 10))
	_contenedor_tarjetas.add_child(tarjeta)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	tarjeta.add_child(vbox)

	var fila_top := HBoxContainer.new()
	vbox.add_child(fila_top)

	var lbl_titulo := Label.new()
	lbl_titulo.text = titulo_item
	lbl_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_titulo.add_theme_font_size_override("font_size", 14)
	lbl_titulo.modulate = color_acento
	fila_top.add_child(lbl_titulo)

	var lbl_sub := Label.new()
	lbl_sub.text = subtitulo_item
	lbl_sub.add_theme_font_size_override("font_size", 11)
	lbl_sub.modulate = COLOR_SUBTEXTO
	fila_top.add_child(lbl_sub)

	var lbl_desc := Label.new()
	lbl_desc.text = descripcion
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.add_theme_font_size_override("font_size", 12)
	lbl_desc.modulate = COLOR_TEXTO
	vbox.add_child(lbl_desc)


func _crear_caja(fondo: Color, borde: Color, grosor: int, radio: int, mh: int, mv: int) -> StyleBoxFlat:
	var caja := StyleBoxFlat.new()
	caja.bg_color = fondo
	caja.border_color = borde
	caja.set_border_width_all(grosor)
	caja.set_corner_radius_all(radio)
	caja.content_margin_left = mh
	caja.content_margin_right = mh
	caja.content_margin_top = mv
	caja.content_margin_bottom = mv
	return caja
