extends Control
## Pantalla de inicio: la portada de fondo y el menú (Iniciar, Continuar,
## Opciones, Salir). Es lo primero que se ve al abrir el juego.
## Sigue el mock arte_fuente/referencias/mock-menu-inicio.png.
##
## Controles: ↑/↓ (o W/S) para moverse, Enter/Espacio para elegir.
## También funciona con el mouse.

const PORTADA := preload("res://assets/fondos/portada.png")   # 1280x720 = el doble de la pantalla
const ESCENA_SELECCION := "res://scenes/menu_personaje.tscn"

## Cada opción del menú: el texto y si ya funciona. Las apagadas se ven grises
## y no se pueden elegir (todavía no hay partidas guardadas ni configuración).
const OPCIONES := [
	{"texto": "INICIAR JUEGO", "activa": true},
	{"texto": "CONTINUAR", "activa": false},
	{"texto": "OPCIONES", "activa": false},
	{"texto": "SALIR", "activa": true},
]

## Dónde va el panel del menú: a la derecha, en el hueco entre el logo y el
## monitor de "SERVER DOWN", para no tapar a los personajes.
const ZONA_MENU := Rect2(458, 118, 168, 104)
const ALTO_OPCION := 22
const TAM_LETRA := 10

var _indice := 0
var _etiquetas: Array = []
var _flecha: Label
var _reloj := 0.0


func _ready() -> void:
	theme = Theme.new()
	theme.default_font = Paleta.FUENTE
	theme.default_font_size = 8
	_armar_pantalla()
	_marcar_elegida()

	# Aparece desde negro: arrancamos transparente y un Tween lo lleva a opaco.
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.6)


func _process(delta: float) -> void:
	_reloj += delta
	_flecha.visible = int(_reloj * 4) % 2 == 0  # titila dos veces por segundo


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("mover_arriba"):
		_mover(-1)
	elif evento.is_action_pressed("mover_abajo"):
		_mover(1)
	elif evento.is_action_pressed("continuar"):
		_elegir(_indice)


## Mueve la selección saltando las opciones apagadas.
func _mover(paso: int) -> void:
	var i := _indice
	for _intento in OPCIONES.size():
		i = posmod(i + paso, OPCIONES.size())
		if OPCIONES[i]["activa"]:
			break
	_indice = i
	_reloj = 0.0
	_marcar_elegida()


func _elegir(i: int) -> void:
	if not OPCIONES[i]["activa"]:
		return
	match OPCIONES[i]["texto"]:
		"INICIAR JUEGO":
			get_tree().change_scene_to_file(ESCENA_SELECCION)
		"SALIR":
			get_tree().quit()


# ---------------------------------------------------------------------------
# Armado de la pantalla
# ---------------------------------------------------------------------------

func _armar_pantalla() -> void:
	var pantalla := get_viewport_rect().size   # 640x360

	# La portada ocupa toda la pantalla. La imagen es el doble de grande
	# (1280x720), así en una ventana de 1280x720 se ve píxel por píxel.
	# Filtro "lineal" para que en pantalla completa (1920x1080) no se vea dentada.
	var fondo := TextureRect.new()
	fondo.texture = PORTADA
	# Ojo con el orden: primero expand_mode (permite achicarla) y después size.
	# Al revés, Godot no la deja ser más chica que la imagen y queda al doble.
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.size = pantalla
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(fondo)

	# Panel oscuro semitransparente detrás del menú, para que se lea bien.
	var panel := Panel.new()
	panel.position = ZONA_MENU.position
	panel.size = ZONA_MENU.size
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(Paleta.BARRA, 0.78)
	estilo.border_color = Color(Paleta.AMARILLO, 0.8)
	estilo.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", estilo)
	add_child(panel)

	for i in OPCIONES.size():
		var opcion: Dictionary = OPCIONES[i]
		var etiqueta := _texto(opcion["texto"], TAM_LETRA,
			Vector2(ZONA_MENU.position.x + 24, ZONA_MENU.position.y + 13 + i * ALTO_OPCION))
		etiqueta.mouse_filter = Control.MOUSE_FILTER_STOP  # que reciba el mouse
		etiqueta.mouse_entered.connect(_al_pasar_mouse.bind(i))
		etiqueta.gui_input.connect(_al_clic.bind(i))
		_etiquetas.append(etiqueta)

	_flecha = _texto(">", TAM_LETRA, Vector2.ZERO)
	_flecha.add_theme_color_override("font_color", Paleta.AMARILLO)

	var copyright := _texto("© 2026 DEVOPS STUDIO", 8, Vector2(0, pantalla.y - 14))
	copyright.size.x = pantalla.x
	copyright.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _al_pasar_mouse(i: int) -> void:
	if OPCIONES[i]["activa"] and i != _indice:
		_indice = i
		_marcar_elegida()


func _al_clic(evento: InputEvent, i: int) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_elegir(i)


## Pinta las opciones: la elegida en blanco con la flecha, las activas en gris
## claro y las apagadas en gris oscuro.
func _marcar_elegida() -> void:
	for i in _etiquetas.size():
		var color := Paleta.GRIS
		if not OPCIONES[i]["activa"]:
			color = Color(Paleta.GRIS, 0.6)
		elif i == _indice:
			color = Paleta.BLANCO
		_etiquetas[i].add_theme_color_override("font_color", color)
	_flecha.position = _etiquetas[_indice].position - Vector2(16, 0)


## Texto con la fuente pixelada y contorno oscuro.
func _texto(contenido: String, tamano: int, pos: Vector2) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.position = pos
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", Paleta.BLANCO)
	etiqueta.add_theme_color_override("font_outline_color", Paleta.BORDE_TEXTO)
	etiqueta.add_theme_constant_override("outline_size", 4)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(etiqueta)
	return etiqueta
