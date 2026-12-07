extends CanvasLayer
## La ventanita de preguntas. Es un CanvasLayer: una capa que se dibuja
## encima del juego y no se mueve con el mundo (como un HUD).
## Flujo: el nivel llama a mostrar(...) -> el jugador elige -> mostramos si
## acertó y la explicación -> con Enter emitimos la señal "respondida".

signal respondida(acerto: bool)

const COLOR_BIEN := Color(0.55, 1.0, 0.55)
const COLOR_MAL := Color(1.0, 0.5, 0.5)

var _pregunta: Dictionary
var _tiempo_restante := 0.0
var _esperando_respuesta := false
var _esperando_continuar := false
var _acerto := false

@onready var quien: Label = $Panel/Margen/Caja/Quien
@onready var texto: Label = $Panel/Margen/Caja/Pregunta
@onready var opciones: VBoxContainer = $Panel/Margen/Caja/Opciones
@onready var barra: ProgressBar = $Panel/Margen/Caja/Tiempo
@onready var resultado: Label = $Panel/Margen/Caja/Resultado


func mostrar(pregunta: Dictionary, nombre_usuario: String, segundos: float) -> void:
	_pregunta = pregunta
	quien.text = "%s te frena y te pregunta:" % nombre_usuario
	texto.text = pregunta["pregunta"]
	resultado.text = "Respondé con las teclas 1-4 o con el mouse."

	# Borramos los botones de la pregunta anterior y creamos uno por opción.
	for hijo in opciones.get_children():
		opciones.remove_child(hijo)
		hijo.queue_free()
	var lista: Array = pregunta["opciones"]
	for i in lista.size():
		var boton := Button.new()
		boton.text = "%d) %s" % [i + 1, lista[i]]
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		boton.focus_mode = Control.FOCUS_NONE  # que Enter no "apriete" botones
		boton.add_theme_font_size_override("font_size", 11)
		boton.pressed.connect(_elegir.bind(i))  # bind = le pasa "i" al hacer clic
		opciones.add_child(boton)

	_tiempo_restante = segundos
	barra.max_value = segundos
	barra.value = segundos
	_esperando_respuesta = true
	_esperando_continuar = false
	visible = true


## _process corre una vez por cuadro: lo usamos para el reloj.
func _process(delta: float) -> void:
	if not _esperando_respuesta:
		return
	_tiempo_restante -= delta
	barra.value = _tiempo_restante
	if _tiempo_restante <= 0.0:
		_elegir(-1)  # -1 = no contestó a tiempo


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	if _esperando_respuesta:
		for i in opciones.get_child_count():
			if evento.is_action_pressed("responder_%d" % (i + 1)):
				get_viewport().set_input_as_handled()
				_elegir(i)
				return
	elif _esperando_continuar and evento.is_action_pressed("continuar"):
		get_viewport().set_input_as_handled()
		_esperando_continuar = false
		visible = false
		respondida.emit(_acerto)


func _elegir(indice: int) -> void:
	if not _esperando_respuesta:
		return
	_esperando_respuesta = false
	var correcta := int(_pregunta["correcta"])
	_acerto = indice == correcta

	for j in opciones.get_child_count():
		var boton: Button = opciones.get_child(j)
		boton.disabled = true
		if j == correcta:
			boton.modulate = COLOR_BIEN
		elif j == indice:
			boton.modulate = COLOR_MAL

	var titulo := "¡Bien! "
	if indice == -1:
		titulo = "¡Se te acabó el tiempo! "
	elif not _acerto:
		titulo = "¡Mal! Volvés al principio. "
	resultado.text = titulo + str(_pregunta.get("explicacion", "")) + "\n[Enter para seguir]"
	_esperando_continuar = true
