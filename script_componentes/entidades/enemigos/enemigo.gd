class_name Enemigo
extends EnemigoBase
## Wrapper de compatibilidad: delega cada enemigo a su clase especializada
## sin invalidar la referencia del nodo durante set_script().

enum Rol { PERSEGUIDOR, EMBESTIDOR, ARTILLERO, VANGUARDIA }

const COSTES := [1, 2, 3, 2]
const SCRIPTS_ROL := [
	preload("res://script_componentes/entidades/enemigos/EnemigoPerseguidor.gd"),
	preload("res://script_componentes/entidades/enemigos/EnemigoEmbestidor.gd"),
	preload("res://script_componentes/entidades/enemigos/EnemigoArtillero.gd"),
	preload("res://script_componentes/entidades/enemigos/EnemigoVanguardia.gd")
]

@export var rol: Rol = Rol.PERSEGUIDOR


func _ready() -> void:
	configurar_rol(rol)


func configurar_rol(nuevo_rol: Rol) -> void:
	rol = nuevo_rol
	var idx := clampi(int(rol), 0, SCRIPTS_ROL.size() - 1)

	var nodo: Node3D = self
	var objetivo_guardado := objetivo

	nodo.set_script(SCRIPTS_ROL[idx])
	
	if idx == int(Rol.VANGUARDIA):
		nodo.set("vida_base", 20.0)
		nodo.set("velocidad_base", 21.0)
		nodo.set("dano_contacto", 8.0)
		nodo.set("alcance_ataque", 34.0)
		nodo.set("duracion_aviso", 0.65)
		nodo.set("duracion_recuperacion", 1.25)
		nodo.set("color_rol", Color("#38f9d7"))
		nodo.set("escala_rol", Vector3(0.95, 0.85, 1.15))
		nodo.set("indice_senal", 3)

	if is_instance_valid(objetivo_guardado):
		nodo.set("objetivo", objetivo_guardado)

	nodo.set_process(true)
	nodo.set_physics_process(true)

	if nodo.is_inside_tree() and nodo.has_method("_ready"):
		nodo.call("_ready")
		
	
