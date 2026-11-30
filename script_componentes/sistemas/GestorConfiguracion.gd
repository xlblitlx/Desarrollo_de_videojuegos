extends Node
## Autoload que persiste y aplica la configuración del juego en user://configuracion.cfg:
## sensibilidad de cámara, FOV, buses de audio, modo de pantalla y escala de HUD tipo Minecraft.

signal configuracion_cambiada

const RUTA_CONFIG := "user://configuracion.cfg"

enum ModoPantalla {
	VENTANA,
	PANTALLA_COMPLETA_BORDES,
	PANTALLA_COMPLETA
}

enum EscalaHUD {
	PEQUENO,
	NORMAL,
	GRANDE,
	EXTRA_GRANDE,
	AUTOMATICO
}

const FACTORES_HUD := [0.80, 1.00, 1.25, 1.50]

var sensibilidad_camara: float = 1.0
var fov_camara: float = 75.0
var volumen_general: float = 0.85
var volumen_efectos: float = 0.90
var volumen_musica: float = 0.75
var modo_pantalla: ModoPantalla = ModoPantalla.VENTANA
var escala_hud: EscalaHUD = EscalaHUD.NORMAL


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_asegurar_buses_audio()
	cargar_configuracion()
	aplicar_todo()
	get_tree().node_added.connect(_al_anadir_nodo)


func _asegurar_buses_audio() -> void:
	for nombre_bus in ["Efectos", "Musica"]:
		if AudioServer.get_bus_index(nombre_bus) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, nombre_bus)
			AudioServer.set_bus_send(idx, "Master")


func aplicar_todo() -> void:
	aplicar_audio()
	aplicar_pantalla()
	aplicar_escala_hud()
	aplicar_sensibilidad()
	aplicar_fov()
	configuracion_cambiada.emit()


func aplicar_audio() -> void:
	_asignar_volumen_bus("Master", volumen_general)
	_asignar_volumen_bus("Efectos", volumen_efectos)
	_asignar_volumen_bus("Musica", volumen_musica)


func _asignar_volumen_bus(nombre_bus: String, lineal: float) -> void:
	var idx := AudioServer.get_bus_index(nombre_bus)
	if idx == -1:
		return
	var valor := clampf(lineal, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, valor <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(valor, 0.0001)))


func aplicar_pantalla() -> void:
	match modo_pantalla:
		ModoPantalla.VENTANA:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		ModoPantalla.PANTALLA_COMPLETA_BORDES:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			var pantalla := DisplayServer.window_get_current_screen()
			var rect := DisplayServer.screen_get_usable_rect(pantalla)
			DisplayServer.window_set_position(rect.position)
			DisplayServer.window_set_size(rect.size)
		ModoPantalla.PANTALLA_COMPLETA:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

	if escala_hud == EscalaHUD.AUTOMATICO:
		aplicar_escala_hud()


func obtener_factor_hud() -> float:
	if escala_hud == EscalaHUD.AUTOMATICO:
		var ancho := float(DisplayServer.window_get_size().x)
		if ancho <= 1280.0:
			return 0.85
		elif ancho >= 2560.0:
			return 1.35
		return 1.0
	var idx := clampi(int(escala_hud), 0, FACTORES_HUD.size() - 1)
	return FACTORES_HUD[idx]


func aplicar_escala_hud() -> void:
	var factor := obtener_factor_hud()
	var ventana := get_tree().root
	if ventana != null:
		# Escala toda la capa 2D/UI respetando anclajes (centro, esquinas y bordes) sin alterar el 3D
		ventana.content_scale_factor = factor


func aplicar_sensibilidad() -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador == null:
		return

	# Busca propiedades comunes de sensibilidad en el jugador o en su nodo de cámara
	var candidatos := [jugador] + jugador.get_children()
	for n in candidatos:
		if n.has_method("establecer_sensibilidad_camara"):
			n.establecer_sensibilidad_camara(sensibilidad_camara)
		for prop in ["sensibilidad_camara", "sensibilidad", "sensibilidad_mouse", "sensibilidad_raton"]:
			if prop in n:
				if not n.has_meta("_sens_base_" + prop):
					n.set_meta("_sens_base_" + prop, float(n.get(prop)))
				var base := float(n.get_meta("_sens_base_" + prop))
				n.set(prop, base * sensibilidad_camara)


func aplicar_fov() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var cam := viewport.get_camera_3d()
	if is_instance_valid(cam):
		cam.fov = clampf(fov_camara, 55.0, 115.0)
	var jugador := get_tree().get_first_node_in_group("jugador")
	if is_instance_valid(jugador):
		for n in [jugador] + jugador.get_children():
			for prop in ["fov_base", "fov_normal", "campo_vision"]:
				if prop in n:
					n.set(prop, fov_camara)


func _al_anadir_nodo(nodo: Node) -> void:
	if nodo is Camera3D:
		call_deferred("aplicar_fov")
	elif nodo.is_in_group("jugador"):
		call_deferred("aplicar_sensibilidad")
		call_deferred("aplicar_fov")


func guardar_configuracion() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controles", "sensibilidad_camara", sensibilidad_camara)
	cfg.set_value("controles", "fov_camara", fov_camara)
	cfg.set_value("audio", "volumen_general", volumen_general)
	cfg.set_value("audio", "volumen_efectos", volumen_efectos)
	cfg.set_value("audio", "volumen_musica", volumen_musica)
	cfg.set_value("video", "modo_pantalla", int(modo_pantalla))
	cfg.set_value("interfaz", "escala_hud", int(escala_hud))
	cfg.save(RUTA_CONFIG)


func cargar_configuracion() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_CONFIG) != OK:
		return
	sensibilidad_camara = float(cfg.get_value("controles", "sensibilidad_camara", 1.0))
	fov_camara = float(cfg.get_value("controles", "fov_camara", 75.0))
	volumen_general = float(cfg.get_value("audio", "volumen_general", 0.85))
	volumen_efectos = float(cfg.get_value("audio", "volumen_efectos", 0.90))
	volumen_musica = float(cfg.get_value("audio", "volumen_musica", 0.75))
	modo_pantalla = int(cfg.get_value("video", "modo_pantalla", ModoPantalla.VENTANA)) as ModoPantalla
	escala_hud = int(cfg.get_value("interfaz", "escala_hud", EscalaHUD.NORMAL)) as EscalaHUD
