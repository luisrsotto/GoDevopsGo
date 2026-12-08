extends Node2D
## Arma un nivel a partir de un mapa de texto (data/mapas/nivel_N.txt).
## Cada letra del mapa es un cuadradito de 32x32 píxeles:
##   .  alfombra      ,  baldosa (cocina)     #  pared
##   P  jugador       U  usuario              S  salida
##   E  escritorio (ocupa 2: se escribe EE)   e  escritorio con silla (ee)
##   *  planta        D  dispenser            A  archivero
##   H  heladera      C  cafetera             t  tacho
##   ~  papeles tirados (no molestan, se pisan)
##   -  panel de cubículo de frente (--)      |  panel de costado
## Debajo de un mueble va el mismo piso que tiene a su izquierda.
## Para cambiar la oficina no hace falta tocar código: editás el .txt.

const TAM := 32  ## Tamaño de cada casillero en píxeles.

const ESCENA_JUGADOR := preload("res://scenes/jugador.tscn")
const ESCENA_USUARIO := preload("res://scenes/usuario.tscn")
const ESCENA_SALIDA := preload("res://scenes/salida.tscn")

const COLOR_PARED := Color("d8cfb4")
const COLOR_PARED_BORDE := Color("8c7b5a")

const CARPETA_OFICINA := "res://assets/oficina/"
const PISO_ALFOMBRA := preload("res://assets/oficina/piso_alfombra.png")   # 32x32
const PISO_BALDOSA := preload("res://assets/oficina/piso_baldosa.png")     # 128x128 = 4x4 casilleros
const PAPELES := ["papel_1", "papel_2", "papel_3", "papel_4"]

## Los muebles: qué imagen usa cada letra, cuántos casilleros de ancho ocupa
## y el tamaño de su "huella" (la parte de abajo, con la que chocás).
## Los dibujos son más altos que un casillero: eso está bien, en vista 3/4 los
## muebles "suben" sobre el casillero de arriba.
const MUEBLES := {
	"E": {"imagen": "escritorio", "casilleros": 2, "huella": Vector2(60, 22)},
	"e": {"imagen": "escritorio_con_silla", "casilleros": 2, "huella": Vector2(60, 30)},
	"*": {"imagen": "planta", "casilleros": 1, "huella": Vector2(20, 10)},
	"D": {"imagen": "dispenser", "casilleros": 1, "huella": Vector2(20, 12)},
	"A": {"imagen": "archivero", "casilleros": 1, "huella": Vector2(26, 14)},
	"H": {"imagen": "heladera", "casilleros": 1, "huella": Vector2(32, 18)},
	"C": {"imagen": "cafetera", "casilleros": 1, "huella": Vector2(26, 14)},
	"t": {"imagen": "tacho_chico", "casilleros": 1, "huella": Vector2(14, 8)},
	"-": {"imagen": "panel_frente", "casilleros": 2, "huella": Vector2(64, 12)},
	"|": {"imagen": "panel_costado", "casilleros": 1, "huella": Vector2(14, 32)},
}

## Los usuarios de la oficina: quién es y con qué dibujo aparece.
## Las hojas salen de arte_fuente/usuarios-sheet-v1.jpeg (ver README).
## Se van asignando en orden a cada "U" del mapa; si hay más U que usuarios,
## se repiten.
const USUARIOS := [
	{"nombre": "El gerente", "sprite": preload("res://assets/sprites/usuarios/pelado.png")},
	{"nombre": "Marta de Contaduría", "sprite": preload("res://assets/sprites/usuarios/violeta.png")},
	{"nombre": "Ruben de Compras", "sprite": preload("res://assets/sprites/usuarios/lentes.png")},
	{"nombre": "El pasante", "sprite": preload("res://assets/sprites/usuarios/auriculares.png")},
]

@export var numero_nivel := 1

var jugador: Jugador
var _mapa: PackedStringArray
var _preguntas: Array = []
var _usuario_actual: Node = null
var _cantidad_usuarios := 0
var _termino := false

@onready var objetos: Node2D = $Objetos  # tiene "Y Sort": dibuja según la altura
@onready var pregunta_ui = $PreguntaUI
@onready var info: Label = $HUD/Info
@onready var caja_mensaje: PanelContainer = $HUD/CajaMensaje
@onready var mensaje: Label = $HUD/CajaMensaje/Mensaje


func _ready() -> void:
	_preguntas = Juego.cargar_preguntas(numero_nivel)
	_preguntas.shuffle()  # mezclamos para que no salgan siempre en el mismo orden
	_mapa = Juego.cargar_mapa(numero_nivel)
	_construir_mapa()
	pregunta_ui.respondida.connect(_al_responder)
	caja_mensaje.visible = false
	_actualizar_info()
	queue_redraw()


## _draw dibuja el piso, casillero por casillero, con la textura que toca.
func _draw() -> void:
	for y in _mapa.size():
		for x in _mapa[y].strip_edges().length():
			var destino := Rect2(x * TAM, y * TAM, TAM, TAM)
			if _piso_de(x, y) == ",":
				# La baldosa es una imagen de 4x4 casilleros: usamos el pedazo que
				# corresponde a este casillero, así las juntas quedan alineadas.
				var pedazo := Rect2((x % 4) * TAM, (y % 4) * TAM, TAM, TAM)
				draw_texture_rect_region(PISO_BALDOSA, destino, pedazo)
			else:
				draw_texture_rect(PISO_ALFOMBRA, destino, false)


## Qué piso va en un casillero: "." alfombra o "," baldosa. Si ahí hay otra
## cosa (un mueble, el jugador...), copiamos el piso más cercano a la izquierda.
func _piso_de(x: int, y: int) -> String:
	var fila := _mapa[y].strip_edges()
	for i in range(x, -1, -1):
		if fila[i] == "." or fila[i] == ",":
			return fila[i]
	return "."


func _construir_mapa() -> void:
	for y in _mapa.size():
		var fila := _mapa[y].strip_edges()
		var x := 0
		while x < fila.length():
			var letra := fila[x]
			# Usamos el borde de ABAJO de cada casillero como "pies" de las cosas:
			# así el Y Sort dibuja delante lo que está más abajo en la pantalla.
			var abajo_izq := Vector2(x * TAM, (y + 1) * TAM)
			var pies := Vector2(x * TAM + TAM / 2.0, (y + 1) * TAM - 4)
			if MUEBLES.has(letra):
				var datos: Dictionary = MUEBLES[letra]
				_crear_mueble(datos, abajo_izq)
				# Un mueble de 2 casilleros se escribe con la letra repetida (EE):
				# salteamos la segunda para no poner dos escritorios encimados.
				x += datos["casilleros"]
				continue
			match letra:
				"#":
					_crear_pared(abajo_izq)
				"~":
					_crear_papeles(x, y, abajo_izq)
				"P":
					jugador = ESCENA_JUGADOR.instantiate()
					jugador.position = pies
					objetos.add_child(jugador)
				"U":
					var usuario := ESCENA_USUARIO.instantiate()
					usuario.position = pies
					var datos: Dictionary = USUARIOS[_cantidad_usuarios % USUARIOS.size()]
					usuario.nombre = datos["nombre"]
					usuario.sprite = datos["sprite"]
					_cantidad_usuarios += 1
					usuario.me_frenaron.connect(_al_frenarte)
					objetos.add_child(usuario)
				"S":
					var salida := ESCENA_SALIDA.instantiate()
					salida.position = abajo_izq
					salida.jugador_llego.connect(_al_llegar_a_la_salida)
					objetos.add_child(salida)
			x += 1


## Un "bloque" es algo sólido: un StaticBody2D con forma de choque + un dibujo.
func _crear_bloque(abajo_izq: Vector2) -> StaticBody2D:
	var cuerpo := StaticBody2D.new()
	cuerpo.position = abajo_izq
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TAM, TAM)
	forma.shape = rect
	forma.position = Vector2(TAM / 2.0, -TAM / 2.0)
	cuerpo.add_child(forma)
	objetos.add_child(cuerpo)
	return cuerpo


func _crear_pared(abajo_izq: Vector2) -> void:
	var cuerpo := _crear_bloque(abajo_izq)
	_rectangulo(cuerpo, Rect2(0, -TAM, TAM, TAM), COLOR_PARED_BORDE)
	_rectangulo(cuerpo, Rect2(1, -TAM + 1, TAM - 2, TAM - 6), COLOR_PARED)


## Un mueble = un StaticBody2D (algo sólido) parado en el medio de sus
## casilleros, con su dibujo y una forma de choque del tamaño de su huella.
func _crear_mueble(datos: Dictionary, abajo_izq: Vector2) -> void:
	var ancho: float = datos["casilleros"] * TAM
	var cuerpo := StaticBody2D.new()
	cuerpo.position = abajo_izq + Vector2(ancho / 2.0, 0)  # centro de abajo = "pies"

	var dibujo := Sprite2D.new()
	dibujo.texture = load(CARPETA_OFICINA + datos["imagen"] + ".png")
	dibujo.centered = false
	# Corremos el dibujo para que su borde de abajo quede en los "pies".
	dibujo.offset = Vector2(-dibujo.texture.get_width() / 2.0, -dibujo.texture.get_height())
	cuerpo.add_child(dibujo)

	var huella: Vector2 = datos["huella"]
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = huella
	forma.shape = rect
	forma.position = Vector2(0, -huella.y / 2.0)
	cuerpo.add_child(forma)
	objetos.add_child(cuerpo)


## Papeles tirados: solo decoración. Van en el piso (no en "Objetos"), así
## siempre quedan debajo de los personajes y no chocan con nada.
func _crear_papeles(x: int, y: int, abajo_izq: Vector2) -> void:
	var papel := Sprite2D.new()
	# Elegimos cuál de los 4 papeles según la posición: siempre sale el mismo
	# en el mismo lugar, pero no todos iguales.
	var cual: String = PAPELES[(x * 7 + y * 3) % PAPELES.size()]
	papel.texture = load(CARPETA_OFICINA + cual + ".png")
	papel.position = abajo_izq + Vector2(TAM / 2.0, -TAM / 2.0)
	add_child(papel)
	move_child(papel, 0)  # primero en la lista = se dibuja abajo de todo


func _rectangulo(padre: Node, zona: Rect2, color: Color) -> void:
	var r := ColorRect.new()
	r.position = zona.position
	r.size = zona.size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(r)


func _al_frenarte(usuario: Node) -> void:
	if _termino or pregunta_ui.visible:
		return
	if _preguntas.is_empty():  # si se acabaron, volvemos a cargar todas
		_preguntas = Juego.cargar_preguntas(numero_nivel)
		_preguntas.shuffle()
	_usuario_actual = usuario
	jugador.puede_moverse = false
	var segundos: float = Juego.datos_personaje()["segundos_para_responder"]
	pregunta_ui.mostrar(_preguntas.pop_back(), usuario.nombre, segundos)


func _al_responder(acerto: bool) -> void:
	if acerto:
		_usuario_actual.quedar_contento()
		jugador.puede_moverse = true
	else:
		_reiniciar()


func _al_llegar_a_la_salida() -> void:
	if _termino:
		return
	_termino = true
	jugador.puede_moverse = false
	mensaje.text = "¡Saliste de la oficina!\nNivel %d superado en %d intento(s).\n\n(Acá te va a esperar César el Polaco...)\n\n[Enter para jugar de nuevo]" % [numero_nivel, Juego.intentos]
	caja_mensaje.visible = true


func _unhandled_input(evento: InputEvent) -> void:
	if _termino and evento.is_action_pressed("continuar"):
		Juego.intentos = 1
		get_tree().reload_current_scene()
	elif pregunta_ui.visible:
		return
	elif evento.is_action_pressed("reiniciar"):
		_reiniciar()
	elif evento.is_action_pressed("volver_menu"):
		get_tree().change_scene_to_file("res://scenes/menu_personaje.tscn")


func _reiniciar() -> void:
	Juego.intentos += 1
	get_tree().reload_current_scene()  # vuelve a cargar el nivel desde cero


func _actualizar_info() -> void:
	var datos := Juego.datos_personaje()
	info.text = "%s  ·  Intento %d  ·  Esc: menú  ·  R: reiniciar" % [datos["nombre"], Juego.intentos]
