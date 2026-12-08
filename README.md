# Go devops go

Juego 2D pixel art (vista de arriba 3/4) hecho con **Godot 4** y **GDScript**, pensado para PC / Steam.

Sos un devops (Gonzalo, que es más rápido, o Susana, que tiene más tiempo para contestar) y querés irte de la oficina. Si te cruzás con un usuario, te frena con una pregunta de informática de opción múltiple. Si le errás, volvés al principio del nivel. Al final de cada nivel te espera César el Polaco.

## Cómo jugar (prototipo)

1. Abrí Godot 4.7 → **Importar** → elegí el archivo `project.godot` de esta carpeta.
2. Apretá **F5** (o el botón ▶ arriba a la derecha).

| Tecla | Acción |
|---|---|
| WASD o flechas | Caminar |
| 1-4 o mouse | Responder |
| Enter / Espacio | Seguir |
| R | Reiniciar el nivel |
| Esc | Volver (nivel → selección de personaje → pantalla de inicio) |

## Cómo está armado

```
project.godot        Configuración (resolución 640x360, pixel art sin suavizado, escena inicial)
scenes/              Escenas = "piezas" armadas con nodos de Godot
  pantalla_inicio.tscn La portada con el menú (escena inicial)
  menu_personaje.tscn  Selección de Gonzalo / Susana
  nivel_1.tscn         El nivel: arma la oficina leyendo el mapa de texto
  jugador.tscn         Tu personaje
  usuario.tscn         El usuario que te frena
  salida.tscn          La puerta para ganar
  pregunta_ui.tscn     La ventana de preguntas
scripts/             El código (GDScript) de cada escena
  juego.gd             Autoload: datos que sobreviven al reinicio (personaje, intentos, teclas)
data/
  mapas/nivel_1.txt    El dibujo de la oficina en letras
  preguntas/nivel_1.json  Las preguntas del nivel 1 (soporte de equipos)
assets/sprites/      Sprites limpios (PNG con transparencia)
arte_fuente/         Las imágenes originales sin limpiar (Godot las ignora)
tools/               Herramientas, ej: limpiar_sprites.py
```

### El mapa
`data/mapas/nivel_1.txt` es la oficina. Cada letra es un casillero de 32x32 píxeles:


| Letra | Qué es | Letra | Qué es |
|---|---|---|---|
| `.` | alfombra | `,` | baldosa (cocina) |
| `#` | pared | `P` | jugador |
| `U` | usuario | `S` | salida |
| `EE` | escritorio (2 casilleros) | `ee` | escritorio con silla |
| `*` | planta | `D` | dispenser |
| `A` | archivero | `H` | heladera |
| `C` | cafetera | `t` | tacho |
| `~` | papeles en el piso | `--` / `\|` | panel de cubículo (frente / costado) |

Debajo de un mueble va el piso que tenga a su izquierda. Las imágenes salen de `assets/oficina/` y el tamaño con el que chocás está en la tabla `MUEBLES` de `scripts/nivel.gd`.
Para cambiar la oficina, editás el texto y volvés a correr el juego.

### Las preguntas
Cada pregunta en `data/preguntas/nivel_1.json` tiene `pregunta`, cuatro `opciones`, `correcta` (la posición de la buena, **empezando en 0**) y una `explicacion` que se muestra después de responder.

### Limpiar sprites nuevos
Las referencias vienen en JPG con el cuadriculado de "transparencia" pintado. Para sacarlo:

```bash
python3 -m venv .venv && .venv/bin/pip install pillow
.venv/bin/python tools/limpiar_sprites.py arte_fuente/gonzalo-sheet-v1.jpeg assets/sprites/gonzalo.png --cols 8 --filas 4 --escala 0.5
```

Si la hoja viene desordenada (varios personajes, sin grilla pareja), se usa `tools/separar_sprites.py` en dos pasos:

```bash
.venv/bin/pip install numpy scipy
# 1) vista con cada figura numerada
.venv/bin/python tools/separar_sprites.py contacto arte_fuente/personajes-sheet-v1.jpeg vista.png
# 2) armar la hoja 8x4 de un personaje eligiendo los números por dirección
.venv/bin/python tools/separar_sprites.py armar arte_fuente/personajes-sheet-v1.jpeg assets/sprites/susana.png \
    --abajo 33,34,35,36,37,38,39,40 --costado 15,16,17,18 --arriba 27,28,30,32
.venv/bin/python tools/separar_sprites.py armar arte_fuente/personajes-sheet-v1.jpeg assets/sprites/cesar.png \
    --abajo 44,45,46,47,48,49,50,52 --costado 19,20,21,8,9,10 --arriba 57,58,59,60
```

Para objetos sueltos (muebles, pisos) se usa una **receta**: un JSON con el número de cada objeto, su nombre y su tamaño en el juego. Ejemplo: `tools/recetas/oficina-objetos-v1.json`.

```bash
.venv/bin/python tools/separar_sprites.py contacto arte_fuente/oficina-objetos-v1.jpeg vista.png --fondo bandas
.venv/bin/python tools/separar_sprites.py receta tools/recetas/oficina-objetos-v1.json
```

`--fondo gris` (el de siempre) anda bien con personajes y objetos grises; `--fondo bandas` respeta lo blanco (papeles, heladera) y saca las sombras. La numeración cambia según el método, así que en la receta cada objeto dice con cuál se numeró.

`--fondo contorno` busca el contorno negro de cada figura y la rellena: es el que va para personajes con ropa blanca (camisas). Así se armaron los usuarios:

```
H=arte_fuente/usuarios-sheet-v1.jpeg; O=assets/sprites/usuarios
.venv/bin/python tools/separar_sprites.py armar $H $O/pelado.png --fondo contorno --ref 0 --abajo 0 --costado 1,2,13,14 --espejar-costado --arriba 15
.venv/bin/python tools/separar_sprites.py armar $H $O/lentes.png --fondo contorno --ref 0 --abajo 4,7 --costado 7 --arriba 8,9,10
.venv/bin/python tools/separar_sprites.py armar $H $O/violeta.png --fondo contorno --ref 0 --abajo 36,40 --costado 16,17,18,19 --arriba 28,33,35,43
.venv/bin/python tools/separar_sprites.py armar $H $O/auriculares.png --fondo contorno --ref 0 --abajo 46,55 --costado 48,49,50 --arriba 52,60,61,62,63
```

## Pendiente (próximos pasos)
- Que los usuarios miren al jugador cuando te frenan.
- César el Polaco como jefe al final del nivel (el sprite ya está en assets/sprites/cesar.png).
- Al exportar: incluir `data/*` en el filtro de archivos del preset de exportación.

## Créditos
- Fuente pixelada: [Press Start 2P](https://fonts.google.com/specimen/Press+Start+2P), de CodeMan38, licencia SIL OFL 1.1 (ver `assets/fuentes/OFL.txt`).
