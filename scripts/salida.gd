extends Area2D
## La puerta de salida. Un Area2D no choca: solo detecta quién entra.

signal jugador_llego


func _ready() -> void:
	body_entered.connect(func(cuerpo: Node2D) -> void:
		if cuerpo.is_in_group("jugador"):
			jugador_llego.emit()
	)
