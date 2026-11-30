class_name MenuConfiguracion
extends CanvasLayer
## Menú modal de configuración con scroll adaptativo, FOV, sensibilidad, audio, pantalla y escala HUD.

signal menu_cerrado

@export var abrir_con_escape: bool = true
@export var pausar_juego_al_abrir: bool = true

const COLOR_FONDO_OSCURO := Color(0.02, 0.05, 0.09, 0.78)
const COLOR_PANEL := Color("#0c1a28f5")
const COLOR_SECCION := Color("#122436")
const COLOR_BORDE := Color("#395267")
const COLOR_CIAN := Color("#5ce6f5")
const COLOR_AMBAR := Color("#f5be6b")
const COLOR_TEXTO := Color("#e8f1f5")
const COLOR_SUBTEXTO := Color("#9fb3c8")

const NOMBRES_PANTALLA := ["Ventana", "Completa con bordes", "Pantalla completa"]
const NOMBRES_HUD := ["Pequeño (80%)", "Normal (100%)", "Grande (125%)", "Extra Grande (150%)", "Automático"]

var _fondo: ColorRect
var _panel: PanelContainer
var _slider_sensibilidad: HSlider
var _lbl_sensibilidad: Label
var _slider_fov: HSlider
var _lbl_fov: Label
var _slider_general: HSlider
var _lbl_general: Label
var _slider_efectos: HSlider
var _lbl_efectos: Label
var _slider_musica: HSlider
var _lbl_musica: Label
var _btn_pantalla: Button
var _btn_hud: Button


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_meta("ignorar_escala_hud", true)
	_construir_ui()
	_sincronizar_controles()
	get_viewport().size_changed.connect(_ajustar_tamano_panel)
	_ajustar_tamano_panel()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not abrir_con_escape:
		return
	if event.is_action_pressed("ui_cancel"):
		if visible:
			cerrar()
		else:
			abrir()
		get_viewport().set_input_as_handled()


func abrir() -> void:
	_sincronizar_controles()
	_ajustar_tamano_panel()
	visible = true
	if pausar_juego_al_abrir:
		get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func cerrar() -> void:
	if has_node("/root/GestorConfiguracion"):
		get_node("/root/GestorConfiguracion").guardar_configuracion()
	visible = false
	if pausar_juego_al_abrir:
		get_tree().paused = false
	menu_cerrado.emit()


func _ajustar_tamano_panel() -> void:
	if not is_instance_valid(_panel):
		return
	var tam_visible := get_viewport().get_visible_rect().size
	var ancho := clampf(tam_visible.x - 40.0, 320.0, 560.0)
	var alto := clampf(tam_visible.y - 36.0, 260.0, 560.0)

	_panel.size = Vector2(ancho, alto)
	_panel.position = (tam_visible - _panel.size) * 0.5


func _construir_ui() -> void:
	_fondo = ColorRect.new()
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.color = COLOR_FONDO_OSCURO
	add_child(_fondo)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _crear_caja(COLOR_PANEL, COLOR_BORDE, 1, 12, 22, 18))
	_fondo.add_child(_panel)

	var vbox_principal := VBoxContainer.new()
	vbox_principal.add_theme_constant_override("separation", 12)
	_panel.add_child(vbox_principal)

	# 1. Título fijo arriba
	var titulo := Label.new()
	titulo.text = "CONFIGURACIÓN"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 19)
	titulo.modulate = COLOR_CIAN
	vbox_principal.add_child(titulo)

	# 2. Zona central con Scroll automático
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox_principal.add_child(scroll)

	var margen_scroll := MarginContainer.new()
	margen_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margen_scroll.add_theme_constant_override("margin_right", 6)
	scroll.add_child(margen_scroll)

	var vbox_opciones := VBoxContainer.new()
	vbox_opciones.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_opciones.add_theme_constant_override("separation", 10)
	margen_scroll.add_child(vbox_opciones)

	# --- SECCIÓN 1: CONTROLES Y CÁMARA ---
	vbox_opciones.add_child(_crear_cabecera_seccion("CÁMARA Y CONTROLES"))

	var fila_sens := _crear_fila_slider("Sensibilidad de cámara", 0.2, 2.5, 0.05)
	_slider_sensibilidad = fila_sens["slider"]
	_lbl_sensibilidad = fila_sens["valor"]
	_slider_sensibilidad.value_changed.connect(_al_cambiar_sensibilidad)
	vbox_opciones.add_child(fila_sens["contenedor"])

	var fila_fov := _crear_fila_slider("Campo de visión (FOV)", 60.0, 110.0, 1.0)
	_slider_fov = fila_fov["slider"]
	_lbl_fov = fila_fov["valor"]
	_slider_fov.value_changed.connect(_al_cambiar_fov)
	vbox_opciones.add_child(fila_fov["contenedor"])

	# --- SECCIÓN 2: SONIDO ---
	vbox_opciones.add_child(_crear_cabecera_seccion("AUDIO"))

	var fila_gen := _crear_fila_slider("Volumen general", 0.0, 100.0, 1.0)
	_slider_general = fila_gen["slider"]
	_lbl_general = fila_gen["valor"]
	_slider_general.value_changed.connect(_al_cambiar_vol_general)
	vbox_opciones.add_child(fila_gen["contenedor"])

	var fila_sfx := _crear_fila_slider("Efectos (disparos, explosiones, alertas)", 0.0, 100.0, 1.0)
	_slider_efectos = fila_sfx["slider"]
	_lbl_efectos = fila_sfx["valor"]
	_slider_efectos.value_changed.connect(_al_cambiar_vol_efectos)
	vbox_opciones.add_child(fila_sfx["contenedor"])

	var fila_mus := _crear_fila_slider("Música", 0.0, 100.0, 1.0)
	_slider_musica = fila_mus["slider"]
	_lbl_musica = fila_mus["valor"]
	_slider_musica.value_changed.connect(_al_cambiar_vol_musica)
	vbox_opciones.add_child(fila_mus["contenedor"])

	# --- SECCIÓN 3: PANTALLA E INTERFAZ ---
	vbox_opciones.add_child(_crear_cabecera_seccion("PANTALLA E INTERFAZ (HUD)"))

	var fila_pant := _crear_fila_boton("Modo de pantalla")
	_btn_pantalla = fila_pant["boton"]
	_btn_pantalla.pressed.connect(_al_pulsar_pantalla)
	vbox_opciones.add_child(fila_pant["contenedor"])

	var fila_hud := _crear_fila_boton("Tamaño de HUD y menús")
	_btn_hud = fila_hud["boton"]
	_btn_hud.pressed.connect(_al_pulsar_hud)
	vbox_opciones.add_child(fila_hud["contenedor"])

	# 3. Botones inferiores siempre fijos y visibles
	var fila_acciones := HBoxContainer.new()
	fila_acciones.add_theme_constant_override("separation", 10)
	vbox_principal.add_child(fila_acciones)

	var btn_restaurar := _crear_boton_accion("Restaurar por defecto", COLOR_AMBAR)
	btn_restaurar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_restaurar.pressed.connect(_al_restaurar_defecto)
	fila_acciones.add_child(btn_restaurar)

	var btn_volver := _crear_boton_accion("Guardar y volver", COLOR_CIAN)
	btn_volver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_volver.pressed.connect(cerrar)
	fila_acciones.add_child(btn_volver)


func _crear_cabecera_seccion(texto: String) -> Label:
	var lbl := Label.new()
	lbl.text = texto
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.modulate = COLOR_SUBTEXTO
	return lbl


func _crear_fila_slider(etiqueta: String, min_v: float, max_v: float, paso: float) -> Dictionary:
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", _crear_caja(COLOR_SECCION, Color.TRANSPARENT, 0, 8, 12, 8))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	caja.add_child(hbox)

	var lbl := Label.new()
	lbl.text = etiqueta
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.modulate = COLOR_TEXTO
	hbox.add_child(lbl)

	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(135.0, 20.0)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = paso
	hbox.add_child(slider)

	var lbl_val := Label.new()
	lbl_val.custom_minimum_size = Vector2(48.0, 0.0)
	lbl_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_val.add_theme_font_size_override("font_size", 13)
	lbl_val.modulate = COLOR_CIAN
	hbox.add_child(lbl_val)

	return {"contenedor": caja, "slider": slider, "valor": lbl_val}


func _crear_fila_boton(etiqueta: String) -> Dictionary:
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", _crear_caja(COLOR_SECCION, Color.TRANSPARENT, 0, 8, 12, 8))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	caja.add_child(hbox)

	var lbl := Label.new()
	lbl.text = etiqueta
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.modulate = COLOR_TEXTO
	hbox.add_child(lbl)

	var btn := _crear_boton_accion("Opción", COLOR_CIAN)
	btn.custom_minimum_size = Vector2(195.0, 30.0)
	hbox.add_child(btn)

	return {"contenedor": caja, "boton": btn}


func _crear_boton_accion(texto: String, color_borde: Color) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", COLOR_TEXTO)
	btn.add_theme_stylebox_override("normal", _crear_caja(Color("#193148"), color_borde, 1, 6, 10, 6))
	btn.add_theme_stylebox_override("hover", _crear_caja(Color("#234463"), color_borde, 1, 6, 10, 6))
	btn.add_theme_stylebox_override("pressed", _crear_caja(Color("#0f2030"), color_borde, 1, 6, 10, 6))
	return btn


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


func _sincronizar_controles() -> void:
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg == null:
		return

	_slider_sensibilidad.set_value_no_signal(cfg.sensibilidad_camara)
	_lbl_sensibilidad.text = "%.2fx" % cfg.sensibilidad_camara

	_slider_fov.set_value_no_signal(cfg.fov_camara)
	_lbl_fov.text = "%d°" % int(round(cfg.fov_camara))

	_slider_general.set_value_no_signal(round(cfg.volumen_general * 100.0))
	_lbl_general.text = "%d%%" % int(round(cfg.volumen_general * 100.0))

	_slider_efectos.set_value_no_signal(round(cfg.volumen_efectos * 100.0))
	_lbl_efectos.text = "%d%%" % int(round(cfg.volumen_efectos * 100.0))

	_slider_musica.set_value_no_signal(round(cfg.volumen_musica * 100.0))
	_lbl_musica.text = "%d%%" % int(round(cfg.volumen_musica * 100.0))

	_btn_pantalla.text = NOMBRES_PANTALLA[clampi(int(cfg.modo_pantalla), 0, NOMBRES_PANTALLA.size() - 1)]
	_btn_hud.text = NOMBRES_HUD[clampi(int(cfg.escala_hud), 0, NOMBRES_HUD.size() - 1)]


func _al_cambiar_sensibilidad(val: float) -> void:
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg:
		cfg.sensibilidad_camara = val
		cfg.aplicar_sensibilidad()
	_lbl_sensibilidad.text = "%.2fx" % val


func _al_cambiar_fov(val: float) -> void:
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg:
		cfg.fov_camara = val
		cfg.aplicar_fov()
	_lbl_fov.text = "%d°" % int(round(val))


func _al_cambiar_vol_general(val: float) -> void:
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg:
		cfg.volumen_general = val / 100.0
		cfg.aplicar_audio()
	_lbl_general.text = "%d%%" % int(val)


func _al_cambiar_vol_efectos(val: float) -> void:
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg:
		cfg.volumen_efectos = val / 100.0
		cfg.aplicar_audio()
	_lbl_efectos.text = "%d%%" % int(val)


func _al_cambiar_vol_musica(val: float) -> void:
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg:
		cfg.volumen_musica = val / 100.0
		cfg.aplicar_audio()
	_lbl_musica.text = "%d%%" % int(val)


func _al_pulsar_pantalla() -> void:
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg == null:
		return
	var siguiente := (int(cfg.modo_pantalla) + 1) % NOMBRES_PANTALLA.size()
	cfg.modo_pantalla = siguiente
	cfg.aplicar_pantalla()
	_btn_pantalla.text = NOMBRES_PANTALLA[siguiente]
	call_deferred("_ajustar_tamano_panel")


func _al_pulsar_hud() -> void:
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg == null:
		return
	var siguiente := (int(cfg.escala_hud) + 1) % NOMBRES_HUD.size()
	cfg.escala_hud = siguiente
	cfg.aplicar_escala_hud()
	_btn_hud.text = NOMBRES_HUD[siguiente]
	call_deferred("_ajustar_tamano_panel")


func _al_restaurar_defecto() -> void:
	var cfg := get_node_or_null("/root/GestorConfiguracion")
	if cfg == null:
		return
	cfg.sensibilidad_camara = 1.0
	cfg.fov_camara = 75.0
	cfg.volumen_general = 0.85
	cfg.volumen_efectos = 0.90
	cfg.volumen_musica = 0.75
	cfg.modo_pantalla = cfg.ModoPantalla.VENTANA
	cfg.escala_hud = cfg.EscalaHUD.NORMAL
	cfg.aplicar_todo()
	_sincronizar_controles()
	call_deferred("_ajustar_tamano_panel")
