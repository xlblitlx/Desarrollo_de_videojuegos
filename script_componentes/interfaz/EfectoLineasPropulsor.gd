class_name EfectoLineasPropulsor
extends CanvasLayer
## Líneas de velocidad radiales discretas y ultraligeras (bajo consumo de GPU)
## que aparecen suavemente en los bordes al usar el propulsor.

@export var color_lineas: Color = Color(0.82, 0.96, 1.0, 1.0)
@export_range(0.0, 1.0) var intensidad_maxima: float = 0.36
@export var densidad_lineas: float = 68.0
@export var velocidad_animacion: float = 14.0
@export var radio_centro_libre: float = 0.56
@export var suavizado_transicion: float = 7.0

const CODIGO_SHADER := """
shader_type canvas_item;

uniform float intensidad : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_linea : source_color = vec4(0.82, 0.96, 1.0, 1.0);
uniform float densidad = 68.0;
uniform float velocidad = 14.0;
uniform float radio_centro = 0.56;

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	if (intensidad <= 0.001) {
		discard;
	}

	vec2 uv = UV * 2.0 - 1.0;
	float dist = length(uv);

	// Descarta el centro de la pantalla: cero gasto de GPU en el interior
	if (dist < radio_centro) {
		discard;
	}

	float angulo = atan(uv.y, uv.x);
	float sector_f = (angulo + PI) / TAU * densidad;
	float sector = floor(sector_f);
	float semilla = hash(sector * 17.13);

	// Dibuja ~45% de los sectores para mantener el efecto limpio y orgánico
	if (semilla < 0.55) {
		discard;
	}

	float pos_en_sector = fract(sector_f);
	float dist_angular = abs(pos_en_sector - 0.5);

	// Aguja fina pero visible (~2-3 px en el borde)
	float borde_factor = clamp((dist - radio_centro) / (1.30 - radio_centro), 0.0, 1.0);
	float grosor = mix(0.012, 0.048, borde_factor);
	float linea = 1.0 - smoothstep(0.0, grosor, dist_angular);

	// Movimiento radial hacia afuera
	float pulso = fract(dist * 2.2 - TIME * velocidad * (0.75 + semilla * 0.45) + semilla * 12.0);
	float trazo = smoothstep(0.10, 0.35, pulso) * (1.0 - smoothstep(0.65, 0.95, pulso));

	float alfa = linea * borde_factor * trazo * intensidad;
	COLOR = vec4(color_linea.rgb, alfa * color_linea.a);
}
"""

var _rect: ColorRect
var _material: ShaderMaterial
var _jugador: Jugador = null
var _intensidad_actual: float = 0.0


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_PAUSABLE

	var shader := Shader.new()
	shader.code = CODIGO_SHADER

	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter("color_linea", color_lineas)
	_material.set_shader_parameter("densidad", densidad_lineas)
	_material.set_shader_parameter("velocidad", velocidad_animacion)
	_material.set_shader_parameter("radio_centro", radio_centro_libre)
	_material.set_shader_parameter("intensidad", 0.0)

	_rect = ColorRect.new()
	_rect.anchor_left = 0.0
	_rect.anchor_top = 0.0
	_rect.anchor_right = 1.0
	_rect.anchor_bottom = 1.0
	_rect.offset_left = 0.0
	_rect.offset_top = 0.0
	_rect.offset_right = 0.0
	_rect.offset_bottom = 0.0
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _material
	add_child(_rect)


func _process(delta: float) -> void:
	if not is_instance_valid(_jugador):
		_jugador = get_tree().get_first_node_in_group("jugador") as Jugador
		if _jugador == null:
			return

	var propulsando := _jugador.propulsor_activo and not _jugador.propulsor_agotado
	var objetivo := intensidad_maxima if propulsando else 0.0

	_intensidad_actual = lerpf(_intensidad_actual, objetivo, clampf(suavizado_transicion * delta, 0.0, 1.0))
	_rect.visible = _intensidad_actual > 0.005
	if _rect.visible:
		_material.set_shader_parameter("intensidad", _intensidad_actual)
