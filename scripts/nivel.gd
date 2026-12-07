extends Node2D
## Arma un nivel a partir de un mapa de texto (data/mapas/nivel_N.txt).
## Cada letra del mapa es un cuadradito de 32x32 píxeles:
##   #  pared         E  escritorio      .  piso
##   P  jugador       U  usuario         S  salida
## Para cambiar la oficina no hace falta tocar código: editás el .txt.

const TAM := 32  ## Tamaño de cada casillero en píxeles.

const ESCENA_JUGADOR := preload("res://scenes/jugador.tscn")
const ESCENA_USUARIO := preload("res://scenes/usuario.tscn")
const ESCENA_SALIDA := preload("res://scenes/salida.tscn")

const COLOR_PISO_A := Color("6b6656")
const COLOR_PISO_B := Color("666151")
const COLOR_PARED := Color("d8cfb4")
const COLOR_PARED_BORDE := Color("8c7b5a")
const COLOR_ESCRITORIO := Color("8a5a35")
const COLOR_MONITOR := Color("cfcab8")
const COLOR_PANTALLA := Color("1f2a2a")

const NOMBRES_USUARIOS := ["Marta de Contaduría", "Ruben de Compras", "La pasante", "El gerente"]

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


## _draw dibuja el piso (una alfombra a cuadritos).
func _draw() -> void:
	for y in _mapa.size():
		for x in _mapa[y].strip_edges().length():
			var color := COLOR_PISO_A if (x + y) % 2 == 0 else COLOR_PISO_B
			draw_rect(Rect2(x * TAM, y * TAM, TAM, TAM), color)


func _construir_mapa() -> void:
	for y in _mapa.size():
		var fila := _mapa[y].strip_edges()
		for x in fila.length():
			# Usamos el borde de ABAJO de cada casillero como "pies" de las cosas:
			# así el Y Sort dibuja delante lo que está más abajo en la pantalla.
			var abajo_izq := Vector2(x * TAM, (y + 1) * TAM)
			var pies := Vector2(x * TAM + TAM / 2.0, (y + 1) * TAM - 4)
			match fila[x]:
				"#":
					_crear_pared(abajo_izq)
				"E":
					_crear_escritorio(abajo_izq)
				"P":
					jugador = ESCENA_JUGADOR.instantiate()
					jugador.position = pies
					objetos.add_child(jugador)
				"U":
					var usuario := ESCENA_USUARIO.instantiate()
					usuario.position = pies
					usuario.nombre = NOMBRES_USUARIOS[_cantidad_usuarios % NOMBRES_USUARIOS.size()]
					_cantidad_usuarios += 1
					usuario.me_frenaron.connect(_al_frenarte)
					objetos.add_child(usuario)
				"S":
					var salida := ESCENA_SALIDA.instantiate()
					salida.position = abajo_izq
					salida.jugador_llego.connect(_al_llegar_a_la_salida)
					objetos.add_child(salida)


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


func _crear_escritorio(abajo_izq: Vector2) -> void:
	var cuerpo := _crear_bloque(abajo_izq)
	_rectangulo(cuerpo, Rect2(0, -22, TAM, 20), COLOR_ESCRITORIO)       # mesa
	_rectangulo(cuerpo, Rect2(8, -34, 16, 14), COLOR_MONITOR)           # monitor
	_rectangulo(cuerpo, Rect2(10, -32, 12, 9), COLOR_PANTALLA)          # pantalla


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
	elif evento.is_action_pressed("cambiar_personaje"):
		Juego.cambiar_personaje()
		Juego.intentos = 1
		get_tree().reload_current_scene()


func _reiniciar() -> void:
	Juego.intentos += 1
	get_tree().reload_current_scene()  # vuelve a cargar el nivel desde cero


func _actualizar_info() -> void:
	var datos := Juego.datos_personaje()
	info.text = "%s  ·  Intento %d  ·  Tab: cambiar personaje  ·  R: reiniciar" % [datos["nombre"], Juego.intentos]
