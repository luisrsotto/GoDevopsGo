class_name Paleta
## Los colores y la fuente del juego, en un solo lugar.
## Salen de los mocks de arte_fuente/referencias/ (oficina retro, tonos oliva,
## letras amarillas con borde oscuro, barras negras arriba y abajo).
## Como tiene "class_name", desde cualquier script se usa así: Paleta.AMARILLO

const FUENTE := preload("res://assets/fuentes/PressStart2P-Regular.ttf")

# Fondo: la alfombra oliva de la oficina.
const ALFOMBRA := Color("3b3c2e")
const ALFOMBRA_OSCURA := Color("33342a")
const BARRA := Color("0b0b0b")          # barras negras de arriba y abajo

# Textos.
const BLANCO := Color("f0ede4")
const GRIS := Color("a8a69c")
const AMARILLO := Color("f2c84b")       # títulos, apodos, flecha de selección
const CELESTE := Color("8fc8e8")        # "JUGADOR 1"
const BORDE_TEXTO := Color("1a1208")    # contorno oscuro de las letras grandes

# Logo "GO DEVOPS GO!!!".
const LOGO_AMARILLO := Color("f5d66b")
const LOGO_NARANJA := Color("e8913a")
const LOGO_ROSA := Color("d9545a")
const LOGO_VIOLETA := Color("573379")
const LOGO_AZUL := Color("3b6a7a")
