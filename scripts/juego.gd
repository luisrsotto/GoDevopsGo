extends Node
## "Juego" es un AUTOLOAD: un nodo que Godot crea solo al arrancar y que vive
## durante todo el juego (está registrado en project.godot, sección [autoload]).
## Sirve para guardar cosas que NO se tienen que perder cuando la escena se
## reinicia: qué personaje elegiste, cuántos intentos llevás, etc.
## Desde cualquier script lo usás así: Juego.datos_personaje()

## Datos de cada personaje jugable. Para agregar uno nuevo, sumás una entrada acá.
const PERSONAJES := {
	"gonzalo": {
		"nombre": "Gonzalo",
		"apodo": "El resolvedor de cables",
		"descripcion": "Fuerza y rapidez con servidores",
		"color_retrato": Color("3f547f"),  # fondo azul del retrato en el menú
		"color_marco": Color("8fc8e8"),
		"velocidad": 150.0,               # píxeles por segundo (es el rápido)
		"segundos_para_responder": 10.0,
		"sprite": "res://assets/sprites/gonzalo.png",
		"tinte": Color.WHITE,
	},
	"susana": {
		"nombre": "Susana",
		"apodo": "La depuradora",
		"descripcion": "Precisión con el código",
		"color_retrato": Color("6c4770"),  # fondo violeta
		"color_marco": Color("d8d0c8"),
		"velocidad": 115.0,
		"segundos_para_responder": 16.0,  # piensa con más calma
		"sprite": "res://assets/sprites/susana.png",
		"tinte": Color.WHITE,
	},
}

var personaje_elegido := "gonzalo"  ## Lo cambia el menú de selección.
var intentos := 1  ## Cuántas veces arrancaste el nivel actual.


func _ready() -> void:
	_configurar_teclas()


func datos_personaje() -> Dictionary:
	return PERSONAJES[personaje_elegido]


## Lee el JSON de preguntas de un nivel y devuelve la lista de preguntas.
func cargar_preguntas(nivel: int) -> Array:
	var ruta := "res://data/preguntas/nivel_%d.json" % nivel
	var datos = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if datos == null or not datos.has("preguntas"):
		push_error("No pude leer las preguntas de " + ruta)
		return []
	return datos["preguntas"]


## Lee el mapa (dibujo en texto) de un nivel.
func cargar_mapa(nivel: int) -> PackedStringArray:
	var ruta := "res://data/mapas/nivel_%d.txt" % nivel
	return FileAccess.get_file_as_string(ruta).strip_edges().split("\n")


## Registra las teclas del juego. Lo hacemos por código para que se lea fácil:
## cada "acción" tiene un nombre y una o más teclas que la disparan.
func _configurar_teclas() -> void:
	_agregar_accion("mover_arriba", [KEY_W, KEY_UP])
	_agregar_accion("mover_abajo", [KEY_S, KEY_DOWN])
	_agregar_accion("mover_izquierda", [KEY_A, KEY_LEFT])
	_agregar_accion("mover_derecha", [KEY_D, KEY_RIGHT])
	_agregar_accion("responder_1", [KEY_1, KEY_KP_1])
	_agregar_accion("responder_2", [KEY_2, KEY_KP_2])
	_agregar_accion("responder_3", [KEY_3, KEY_KP_3])
	_agregar_accion("responder_4", [KEY_4, KEY_KP_4])
	_agregar_accion("continuar", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE])
	_agregar_accion("reiniciar", [KEY_R])
	_agregar_accion("volver_menu", [KEY_ESCAPE])


func _agregar_accion(nombre: String, teclas: Array) -> void:
	if not InputMap.has_action(nombre):
		InputMap.add_action(nombre)
	for tecla in teclas:
		var evento := InputEventKey.new()
		evento.physical_keycode = tecla
		InputMap.action_add_event(nombre, evento)
