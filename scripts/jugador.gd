class_name Jugador
extends CharacterBody2D
## El personaje que manejás. CharacterBody2D es el tipo de nodo de Godot
## pensado para personajes: se mueve con move_and_slide() y choca solo con
## paredes y muebles.

## El sprite sheet tiene 8 columnas (cuadros de la animación) y 4 filas
## (direcciones). Estas constantes dicen qué fila es cada dirección.
const FILA_ABAJO := 0
const FILA_COSTADO := 1  # mira a la izquierda; para la derecha lo espejamos
const FILA_ARRIBA := 3
const CUADROS_POR_FILA := 8
const CUADROS_POR_SEGUNDO := 10.0

var velocidad := 150.0
var puede_moverse := true  ## El nivel lo pone en false mientras hay una pregunta.

var _fila := FILA_ABAJO
var _reloj_animacion := 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("jugador")  # así los usuarios y la salida nos reconocen
	var datos := Juego.datos_personaje()
	velocidad = datos["velocidad"]
	sprite.texture = load(datos["sprite"])
	sprite.modulate = datos["tinte"]


## _physics_process corre 60 veces por segundo. "delta" es el tiempo desde la
## vuelta anterior (≈0.016 s).
func _physics_process(delta: float) -> void:
	var direccion := Vector2.ZERO
	if puede_moverse:
		# get_vector devuelve hacia dónde apretás: (-1..1, -1..1), ya normalizado
		# para que en diagonal no vayas más rápido.
		direccion = Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo")
	velocity = direccion * velocidad
	move_and_slide()
	_animar(direccion, delta)


func _animar(direccion: Vector2, delta: float) -> void:
	if direccion == Vector2.ZERO:
		# Quieto: mostramos el primer cuadro de la fila actual.
		_reloj_animacion = 0.0
		sprite.frame = _fila * CUADROS_POR_FILA
		return

	# Elegimos la fila según hacia dónde camina más.
	if absf(direccion.x) > absf(direccion.y):
		_fila = FILA_COSTADO
		sprite.flip_h = direccion.x > 0  # espejo para mirar a la derecha
	else:
		_fila = FILA_ABAJO if direccion.y > 0 else FILA_ARRIBA
		sprite.flip_h = false

	_reloj_animacion += delta * CUADROS_POR_SEGUNDO
	sprite.frame = _fila * CUADROS_POR_FILA + int(_reloj_animacion) % CUADROS_POR_FILA
