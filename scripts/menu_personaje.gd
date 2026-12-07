extends Control
## Pantalla de selección de personaje. Se llega desde la pantalla de inicio.
## El diseño sigue el mock arte_fuente/referencias/mock-seleccion-personaje.png.
##
## Las tarjetas se arman por código a partir de Juego.PERSONAJES: si mañana
## agregás un personaje nuevo allá, aparece acá solo, sin tocar este archivo.
##
## Controles: ←/→ (o A/D) para elegir, Enter/Espacio para jugar, Esc para volver.
## También se puede hacer clic en un retrato.

const ESCENA_NIVEL := "res://scenes/nivel_1.tscn"
const ESCENA_INICIO := "res://scenes/pantalla_inicio.tscn"
## Si existe esta imagen se usa de fondo; si no, dibujamos una alfombra.
const FONDO_OFICINA := "res://assets/fondos/oficina.png"

## El sprite sheet mide 512x288: 8 columnas x 4 filas -> cada cuadro es de 64x72.
const ANCHO_CUADRO := 64
const ALTO_CUADRO := 72
const CUADROS_POR_FILA := 8
const CUADROS_POR_SEGUNDO := 10.0

## El retrato es un "primer plano": recortamos solo cabeza y torso del cuadro.
const RECORTE_RETRATO := Rect2(8, 12, 48, 44)
const ZOOM_RETRATO := 2.0
const TAM_MARCO := Vector2(104, 96)   # 48x44 * 2 + borde

const ALTO_BARRA := 26

var _ids: Array = []          # ["gonzalo", "susana", ...] en el orden de las tarjetas
var _marcos: Array = []       # el Panel de cada retrato
var _tarjetas: Array = []     # el Control que agrupa cada tarjeta (para apagarla)
var _retratos: Array = []     # AtlasTexture de cada retrato
var _caminantes: Array = []   # AtlasTexture del muñequito que camina al lado
var _indice := 0              # cuál está elegida ahora
var _reloj := 0.0

var _flecha: Label
var _jugador_1: Label


func _ready() -> void:
	# Un "Theme" es la ropa por defecto de todos los controles de esta pantalla:
	# con esto todos los textos usan la fuente pixelada sin tener que repetirlo.
	theme = Theme.new()
	theme.default_font = Paleta.FUENTE
	theme.default_font_size = 8

	_ids = Juego.PERSONAJES.keys()
	# Si ya habías jugado, arrancamos con el último que elegiste.
	_indice = maxi(_ids.find(Juego.personaje_elegido), 0)
	_armar_pantalla()
	_marcar_elegida()


## _process corre una vez por cuadro de pantalla: animamos al elegido y
## hacemos titilar la flecha.
func _process(delta: float) -> void:
	_reloj += delta
	var cuadro := int(_reloj * CUADROS_POR_SEGUNDO) % CUADROS_POR_FILA
	for i in _ids.size():
		var c := cuadro if i == _indice else 0
		_caminantes[i].region = Rect2(c * ANCHO_CUADRO, 0, ANCHO_CUADRO, ALTO_CUADRO)
	# La flecha se prende y se apaga dos veces por segundo.
	_flecha.visible = int(_reloj * 4) % 2 == 0


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("mover_izquierda"):
		_mover_seleccion(-1)
	elif evento.is_action_pressed("mover_derecha"):
		_mover_seleccion(1)
	elif evento.is_action_pressed("continuar"):
		_empezar()
	elif evento.is_action_pressed("volver_menu"):
		get_tree().change_scene_to_file(ESCENA_INICIO)


func _mover_seleccion(paso: int) -> void:
	# posmod es un "resto" que nunca da negativo: desde el primero, ← va al último.
	_indice = posmod(_indice + paso, _ids.size())
	_reloj = 0.0
	_marcar_elegida()


func _empezar() -> void:
	Juego.personaje_elegido = _ids[_indice]
	Juego.intentos = 1
	get_tree().change_scene_to_file(ESCENA_NIVEL)


# ---------------------------------------------------------------------------
# Armado de la pantalla (todo por código, de atrás hacia adelante)
# ---------------------------------------------------------------------------

func _armar_pantalla() -> void:
	var pantalla := get_viewport_rect().size   # 640x360
	_armar_fondo(pantalla)

	# Barra negra de arriba con el nombre de la pantalla.
	_rect(Rect2(0, 0, pantalla.x, ALTO_BARRA), Paleta.BARRA)
	# Sin tilde: esta fuente dibuja las mayúsculas acentuadas como minúsculas.
	_texto("SELECCION DE PERSONAJES", 16, Paleta.BLANCO, Vector2(0, 5), pantalla.x)

	# Título grande amarillo con borde oscuro.
	var titulo := _texto("¡¡¡ELIGE TU DEVOPS!!!", 16, Paleta.AMARILLO, Vector2(0, 44), pantalla.x)
	titulo.add_theme_constant_override("outline_size", 6)

	# Una tarjeta por personaje, repartidas a lo ancho.
	var ancho_columna := pantalla.x / _ids.size()
	for i in _ids.size():
		var centro_x := ancho_columna * (i + 0.5)
		_crear_tarjeta(i, Juego.PERSONAJES[_ids[i]], centro_x)

	# "JUGADOR 1" y la flecha se mueven a la tarjeta elegida en _marcar_elegida.
	_jugador_1 = _texto("JUGADOR 1 ▼", 8, Paleta.CELESTE, Vector2.ZERO, TAM_MARCO.x)
	_flecha = _texto(">", 16, Paleta.AMARILLO, Vector2.ZERO, 16)

	# Barra de abajo con la ayuda de teclas.
	var abajo := pantalla.y - 20
	_rect(Rect2(0, abajo, pantalla.x, 20), Color(Paleta.BARRA, 0.85))
	var ayuda_izq := _texto("[ENTER] ACEPTAR", 8, Paleta.BLANCO, Vector2(12, abajo + 6), 200)
	ayuda_izq.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_texto("[←/→] ELEGIR", 8, Paleta.BLANCO, Vector2(0, abajo + 6), pantalla.x)
	var ayuda_der := _texto("VOLVER [ESC]", 8, Paleta.BLANCO, Vector2(pantalla.x - 212, abajo + 6), 200)
	ayuda_der.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _armar_fondo(pantalla: Vector2) -> void:
	if ResourceLoader.exists(FONDO_OFICINA):
		var foto := TextureRect.new()
		foto.texture = load(FONDO_OFICINA)
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE  # antes que size, si no queda gigante
		foto.size = pantalla
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(foto)
		_rect(Rect2(Vector2.ZERO, pantalla), Color(0, 0, 0, 0.45))  # oscurecemos para leer
		return
	# Sin imagen: alfombra oliva a cuadros grandes, como el piso de la oficina.
	_rect(Rect2(Vector2.ZERO, pantalla), Paleta.ALFOMBRA)
	for y in range(0, int(pantalla.y), 32):
		for x in range(0, int(pantalla.x), 32):
			if (x / 32 + y / 32) % 2 == 0:
				_rect(Rect2(x, y, 32, 32), Paleta.ALFOMBRA_OSCURA)


func _crear_tarjeta(i: int, datos: Dictionary, centro_x: float) -> void:
	var tarjeta := Control.new()
	tarjeta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tarjeta)
	_tarjetas.append(tarjeta)

	var hoja: Texture2D = load(datos["sprite"])
	var x_marco := centro_x - TAM_MARCO.x / 2
	var y_marco := 108.0

	# Marco del retrato: un Panel con fondo de color y borde.
	var marco := Panel.new()
	marco.position = Vector2(x_marco, y_marco)
	marco.size = TAM_MARCO
	marco.clip_contents = true
	marco.gui_input.connect(_al_clic.bind(i))
	tarjeta.add_child(marco)
	_marcos.append(marco)

	# El retrato: una AtlasTexture es "un recorte" de una imagen más grande.
	var retrato := AtlasTexture.new()
	retrato.atlas = hoja
	retrato.region = RECORTE_RETRATO
	var foto := TextureRect.new()
	foto.texture = retrato
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.size = RECORTE_RETRATO.size * ZOOM_RETRATO
	foto.position = (TAM_MARCO - foto.size) / 2 + Vector2(0, 4)
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.add_child(foto)
	_retratos.append(retrato)

	# Al costado, el personaje de cuerpo entero (camina cuando está elegido).
	var cuerpo := AtlasTexture.new()
	cuerpo.atlas = hoja
	cuerpo.region = Rect2(0, 0, ANCHO_CUADRO, ALTO_CUADRO)
	var muneco := TextureRect.new()
	muneco.texture = cuerpo
	muneco.size = Vector2(ANCHO_CUADRO, ALTO_CUADRO)
	muneco.position = Vector2(x_marco - ANCHO_CUADRO - 6, y_marco + TAM_MARCO.y - ALTO_CUADRO)
	muneco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tarjeta.add_child(muneco)
	_caminantes.append(cuerpo)

	# Textos debajo del retrato.
	var ancho := 260.0
	var x := centro_x - ancho / 2
	var y := y_marco + TAM_MARCO.y + 10
	var nombre := _texto(datos["nombre"].to_upper(), 16, Paleta.BLANCO, Vector2(x, y), ancho, tarjeta)
	nombre.add_theme_constant_override("outline_size", 6)
	_texto(datos["apodo"].to_upper(), 8, Paleta.AMARILLO, Vector2(x, y + 24), ancho, tarjeta)
	_texto("- " + datos["descripcion"], 8, Paleta.BLANCO, Vector2(x, y + 38), ancho, tarjeta)
	_texto("Velocidad %d · Responde en %d s" % [datos["velocidad"], datos["segundos_para_responder"]],
		8, Paleta.GRIS, Vector2(x, y + 58), ancho, tarjeta)


func _al_clic(evento: InputEvent, i: int) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_indice = i
		_empezar()


## Resalta el retrato elegido (borde claro y grueso), apaga los demás y mueve
## "JUGADOR 1" y la flecha al elegido.
func _marcar_elegida() -> void:
	for i in _ids.size():
		var datos: Dictionary = Juego.PERSONAJES[_ids[i]]
		var elegida := i == _indice
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = datos["color_retrato"]
		estilo.border_color = datos["color_marco"] if elegida else Paleta.BARRA
		estilo.set_border_width_all(4)
		_marcos[i].add_theme_stylebox_override("panel", estilo)
		_tarjetas[i].modulate = Color.WHITE if elegida else Color(0.6, 0.6, 0.6)

	var marco: Panel = _marcos[_indice]
	_jugador_1.position = marco.position + Vector2(0, -14)
	_flecha.position = marco.position + Vector2(TAM_MARCO.x + 6, TAM_MARCO.y / 2 - 8)


# ---------------------------------------------------------------------------
# Atajos
# ---------------------------------------------------------------------------

func _rect(zona: Rect2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = zona.position
	r.size = zona.size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## Crea un texto centrado en una caja de "ancho" píxeles. Las letras grandes
## llevan contorno oscuro (outline_size se lo agrega quien lo necesite).
func _texto(contenido: String, tamano: int, color: Color, pos: Vector2, ancho: float, padre: Node = self) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.position = pos
	etiqueta.size = Vector2(ancho, tamano + 4)
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_color_override("font_outline_color", Paleta.BORDE_TEXTO)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(etiqueta)
	return etiqueta
