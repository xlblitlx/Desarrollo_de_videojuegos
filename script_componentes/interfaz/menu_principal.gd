class_name MenuPrincipal
extends Control
## Menú de inicio estilizado: Jugar, Configuración, Guía Táctica, Salir y tarjeta de controles.

@export_file("*.tscn") var escena_juego: String = "res://Demo_Orbital.tscn"

const MenuConfiguracionScript := preload("res://script_componentes/interfaz/menu_configuracion.gd")
const GuiaTacticaScript := preload("res://script_componentes/interfaz/GuiaTactica.gd")

const COLOR_PANEL := Color("#0c1a28e6")
const COLOR_TARJETA := Color("#122436d9")
const COLOR_BORDE := Color("#395267")
const COLOR_CIAN := Color("#5ce6f5")
const COLOR_AMBAR := Color("#f5be6b")
const COLOR_ROJO := Color("#ff6b7a")
const COLOR_TEXTO := Color("#e8f1f5")
const COLOR_SUBTEXTO := Color("#9fb3c8")

@onready var contenedor: VBoxContainer = find_child("Contenedor") as VBoxContainer
@onready var titulo: Label = find_child("Titulo") as Label
@onready var subtitulo: Label = find_child("Subtitulo") as Label
@onready var boton_jugar: Button = find_child("BotonJugar") as Button
@onready var boton_salir: Button = find_child("BotonSalir") as Button
@onready var controles: Label = find_child("Controles") as Label

var _boton_config: Button
var _boton_guia: Button
var _menu_config: CanvasLayer
var _guia_tactica: CanvasLayer
var _tiempo: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_estilizar_menu_principal()

	# Instancia el menú de configuración reutilizable
	_menu_config = MenuConfiguracionScript.new()
	_menu_config.name = "MenuConfiguracionPrincipal"
	_menu_config.abrir_con_escape = true
	_menu_config.pausar_juego_al_abrir = false
	_menu_config.menu_cerrado.connect(func(): boton_jugar.grab_focus())
	add_child(_menu_config)

	# Instancia la guía táctica (códice)
	_guia_tactica = GuiaTacticaScript.new()
	_guia_tactica.name = "GuiaTacticaPrincipal"
	_guia_tactica.guia_cerrada.connect(func(): boton_jugar.grab_focus())
	add_child(_guia_tactica)

	boton_jugar.pressed.connect(_al_pulsar_jugar)
	_boton_config.pressed.connect(_al_pulsar_configuracion)
	_boton_guia.pressed.connect(_al_pulsar_guia)
	boton_salir.pressed.connect(_al_pulsar_salir)
	boton_jugar.grab_focus()


func _process(delta: float) -> void:
	_tiempo += delta
	if is_instance_valid(titulo):
		var brillo := 0.92 + 0.08 * sin(_tiempo * 2.4)
		titulo.modulate = Color(COLOR_CIAN.r * brillo, COLOR_CIAN.g * brillo, COLOR_CIAN.b, 1.0)


func _estilizar_menu_principal() -> void:
	if is_instance_valid(contenedor):
		contenedor.add_theme_constant_override("separation", 12)

	if is_instance_valid(titulo):
		titulo.add_theme_font_size_override("font_size", 46)
		titulo.add_theme_color_override("font_outline_color", Color("#06101a"))
		titulo.add_theme_constant_override("outline_size", 8)
		titulo.modulate = COLOR_CIAN

	if is_instance_valid(subtitulo):
		subtitulo.add_theme_font_size_override("font_size", 15)
		subtitulo.modulate = COLOR_SUBTEXTO

	# Estiliza Jugar como botón principal destacado
	if is_instance_valid(boton_jugar):
		boton_jugar.text = "JUGAR"
		_aplicar_estilo_boton(boton_jugar, COLOR_CIAN, Color("#16344d"), 46.0, 16)

	# Crea e inserta el botón de Configuración antes de Salir
	_boton_config = Button.new()
	_boton_config.name = "BotonConfiguracion"
	_boton_config.text = "CONFIGURACIÓN"
	_aplicar_estilo_boton(_boton_config, COLOR_BORDE, Color("#122436"), 42.0, 14)

	# Crea e inserta el botón de Guía Táctica antes de Salir
	_boton_guia = Button.new()
	_boton_guia.name = "BotonGuiaTactica"
	_boton_guia.text = "GUÍA TÁCTICA"
	_aplicar_estilo_boton(_boton_guia, COLOR_AMBAR, Color("#122436"), 42.0, 14)

	if is_instance_valid(boton_salir) and is_instance_valid(boton_salir.get_parent()):
		var padre := boton_salir.get_parent()
		padre.add_child(_boton_config)
		padre.move_child(_boton_config, boton_salir.get_index())
		padre.add_child(_boton_guia)
		padre.move_child(_boton_guia, boton_salir.get_index())

	if is_instance_valid(boton_salir):
		boton_salir.text = "SALIR"
		_aplicar_estilo_boton(boton_salir, COLOR_ROJO, Color("#1c1722"), 40.0, 14)

	# Mejora la legibilidad del bloque inferior de controles
	if is_instance_valid(controles):
		controles.add_theme_font_size_override("font_size", 13)
		controles.add_theme_color_override("font_outline_color", Color("#06101a"))
		controles.add_theme_constant_override("outline_size", 4)
		controles.modulate = COLOR_TEXTO
		controles.text = (
			"CONTROLES DE VUELO\n"
			+ "[ WASD ] Mover nave   ·   [ ESPACIO ] Romper órbita / Propulsor\n"
			+ "[ RATÓN ] Apuntar y disparar   ·   [ ESC ] Pausa y opciones"
		)


func _aplicar_estilo_boton(btn: Button, borde: Color, fondo: Color, alto: float, tam_fuente: int) -> void:
	btn.custom_minimum_size = Vector2(280.0, alto)
	btn.add_theme_font_size_override("font_size", tam_fuente)
	btn.add_theme_color_override("font_color", COLOR_TEXTO)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _crear_caja(fondo, borde, 1, 8, 16, 8))
	btn.add_theme_stylebox_override("hover", _crear_caja(Color("#1f4263"), COLOR_CIAN, 1, 8, 16, 8))
	btn.add_theme_stylebox_override("pressed", _crear_caja(Color("#0c1a28"), COLOR_CIAN, 1, 8, 16, 8))
	btn.add_theme_stylebox_override("focus", _crear_caja(Color("#1f4263"), COLOR_CIAN, 1, 8, 16, 8))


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


func _al_pulsar_jugar() -> void:
	get_tree().change_scene_to_file(escena_juego)


func _al_pulsar_configuracion() -> void:
	_menu_config.call("abrir")


func _al_pulsar_guia() -> void:
	_guia_tactica.call("abrir")


func _al_pulsar_salir() -> void:
	get_tree().quit()
