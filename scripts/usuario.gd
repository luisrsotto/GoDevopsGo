extends StaticBody2D
## Un usuario de la oficina. Es un StaticBody2D (no se mueve y te bloquea el
## paso) con un Area2D alrededor ("ZonaCharla"): cuando entrás en esa zona,
## avisa con la señal "me_frenaron" y el nivel muestra una pregunta.

signal me_frenaron(usuario)

@export var nombre := "Usuario"
## La hoja de sprites del usuario (8x4 cuadros de 64x72, como la de Gonzalo).
## Por ahora están quietos: se usa el primer cuadro (mirando a la cámara).
@export var sprite: Texture2D
var atendido := false

@onready var zona: Area2D = $ZonaCharla
@onready var globo: Label = $Globo


func _ready() -> void:
	if sprite:
		$Sprite2D.texture = sprite
	# "Conectar una señal" = decir qué función se llama cuando pasa algo.
	zona.body_entered.connect(_al_entrar_alguien)


func _al_entrar_alguien(cuerpo: Node2D) -> void:
	if not atendido and cuerpo.is_in_group("jugador"):
		me_frenaron.emit(self)


## Se llama cuando respondiste bien: el usuario agradece y se va.
func quedar_contento() -> void:
	atendido = true
	globo.text = "¡Gracias!"
	$CollisionShape2D.set_deferred("disabled", true)  # ya no bloquea el paso
	# Un Tween anima una propiedad en el tiempo: acá lo hacemos desaparecer.
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.8).set_delay(0.6)
	tween.tween_callback(queue_free)
