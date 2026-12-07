class_name MenuPausa
extends CanvasLayer

@export_file("*.tscn") var escena_menu_principal: String = "res://escenas/menu_principal.tscn"

const MenuConfiguracionScript := preload("res://script_componentes/interfaz/menu_configuracion.gd")
const GuiaTacticaScript := preload("res://script_componentes/interfaz/GuiaTactica.gd")

const COLOR_FONDO_PANTALLA := Color(0.02, 0.05, 0.09, 0.65)
const COLOR_PANEL := Color("#0c1a28eb")
const COLOR_BORDE := Color("#395267")
const COLOR_CIAN := Color("#5ce6f5")
const COLOR_AMBAR := Color("#f5be6b")
const COLOR_ROJO := Color("#ff6b7a")
const COLOR_TEXTO := Color("#e8f1f5")
const COLOR_SUBTEXTO := Color("#9fb3c8")

var _panel: PanelContainer
var _fondo: ColorRect
var _centro: CenterContainer
var _menu_config: CanvasLayer
var _guia_tactica: CanvasLayer


func _ready() -> void:
	layer = 20
	visible = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_ui()

	# Instancia el menú de configuración gestionado desde la pausa
	_menu_config = MenuConfiguracionScript.new()
	_menu_config.name = "MenuConfiguracionPausa"
	_menu_config.abrir_con_escape = false
	_menu_config.pausar_juego_al_abrir = false
	_menu_config.menu_cerrado.connect(_al_cerrar_subventana)
	add_child(_menu_config)

	# Instancia la guía táctica gestionada desde la pausa
	_guia_tactica = GuiaTacticaScript.new()
	_guia_tactica.name = "GuiaTacticaPausa"
	_guia_tactica.abrir_con_escape = false
	_guia_tactica.pausar_juego_al_abrir = false
	_guia_tactica.guia_cerrada.connect(_al_cerrar_subventana)
	add_child(_guia_tactica)

	_mostrar_ui(false)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		# Si está abierto el submenú de configuración, cerrarlo primero
		if is_instance_valid(_menu_config) and _menu_config.visible:
			_menu_config.call("cerrar")
			get_viewport().set_input_as_handled()
			return

		# Si está abierta la guía táctica, cerrarla primero
		if is_instance_valid(_guia_tactica) and _guia_tactica.visible:
			_guia_tactica.call("cerrar")
			get_viewport().set_input_as_handled()
			return

		# Si el juego ya está pausado por otro modal (Mejoras o Game Over), no abrir pausa encima
		if get_tree().paused and not _panel.visible:
			return

		_alternar_pausa()
		get_viewport().set_input_as_handled()


func _alternar_pausa() -> void:
	var pausar := not _panel.visible
	_mostrar_ui(pausar)
	get_tree().paused = pausar
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if pausar else Input.MOUSE_MODE_CAPTURED


func _mostrar_ui(estado: bool) -> void:
	if _fondo:
		_fondo.visible = estado
	if _centro:
		_centro.visible = estado
	if _panel:
		_panel.visible = estado


func _construir_ui() -> void:
	_fondo = ColorRect.new()
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.color = COLOR_FONDO_PANTALLA
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo)

	_centro = CenterContainer.new()
	_centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_centro)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(320.0, 0.0)
	_panel.add_theme_stylebox_override("panel", _crear_caja(COLOR_PANEL, COLOR_BORDE, 1, 12, 26, 22))
	_centro.add_child(_panel)

	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 12)
	_panel.add_child(caja)

	var titulo := Label.new()
	titulo.text = "PAUSA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	titulo.modulate = COLOR_CIAN
	caja.add_child(titulo)

	var subtitulo := Label.new()
	subtitulo.text = "SISTEMAS EN ESPERA"
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.add_theme_font_size_override("font_size", 11)
	subtitulo.modulate = COLOR_SUBTEXTO
	caja.add_child(subtitulo)

	var separador := HSeparator.new()
	separador.modulate = COLOR_BORDE
	caja.add_child(separador)

	var btn_continuar := _crear_boton("Continuar", COLOR_CIAN)
	btn_continuar.pressed.connect(_alternar_pausa)
	caja.add_child(btn_continuar)

	var btn_config := _crear_boton("Configuración", COLOR_BORDE)
	btn_config.pressed.connect(_al_abrir_configuracion)
	caja.add_child(btn_config)

	var btn_guia := _crear_boton("Guía Táctica", COLOR_AMBAR)
	btn_guia.pressed.connect(_al_abrir_guia)
	caja.add_child(btn_guia)

	var btn_reiniciar := _crear_boton("Reiniciar Partida", COLOR_AMBAR)
	btn_reiniciar.pressed.connect(_al_reiniciar)
	caja.add_child(btn_reiniciar)

	var btn_menu := _crear_boton("Menú Principal", COLOR_ROJO)
	btn_menu.pressed.connect(_al_ir_menu)
	caja.add_child(btn_menu)


func _crear_boton(texto: String, color_acento: Color) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(0.0, 40.0)
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", COLOR_TEXTO)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _crear_caja(Color("#122436"), color_acento, 1, 8, 14, 8))
	btn.add_theme_stylebox_override("hover", _crear_caja(Color("#1c3854"), COLOR_CIAN, 1, 8, 14, 8))
	btn.add_theme_stylebox_override("pressed", _crear_caja(Color("#0a1520"), COLOR_CIAN, 1, 8, 14, 8))
	btn.add_theme_stylebox_override("focus", _crear_caja(Color("#1c3854"), COLOR_CIAN, 1, 8, 14, 8))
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


func _al_abrir_configuracion() -> void:
	_mostrar_ui(false)
	_menu_config.call("abrir")


func _al_abrir_guia() -> void:
	_mostrar_ui(false)
	_guia_tactica.call("abrir")


func _al_cerrar_subventana() -> void:
	_mostrar_ui(true)


func _al_reiniciar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _al_ir_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(escena_menu_principal)
