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
| Tab | Cambiar de personaje (Gonzalo / Susana) |

## Cómo está armado

```
project.godot        Configuración (resolución 640x360, pixel art sin suavizado, escena inicial)
scenes/              Escenas = "piezas" armadas con nodos de Godot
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
`#` pared · `E` escritorio · `.` piso · `P` jugador · `U` usuario · `S` salida.
Para cambiar la oficina, editás el texto y volvés a correr el juego.

### Las preguntas
Cada pregunta en `data/preguntas/nivel_1.json` tiene `pregunta`, cuatro `opciones`, `correcta` (la posición de la buena, **empezando en 0**) y una `explicacion` que se muestra después de responder.

### Limpiar sprites nuevos
Las referencias vienen en JPG con el cuadriculado de "transparencia" pintado. Para sacarlo:

```bash
python3 -m venv .venv && .venv/bin/pip install pillow
.venv/bin/python tools/limpiar_sprites.py arte_fuente/gonzalo-sheet-v1.jpeg assets/sprites/gonzalo.png --cols 8 --filas 4 --escala 0.5
```

## Pendiente (próximos pasos)
- Sprite propio de Susana y de los usuarios (hoy son Gonzalo teñido).
- Menú de selección de personaje.
- César el Polaco como jefe al final del nivel.
- Arte de oficina real (tiles) en vez de rectángulos.
- Al exportar: incluir `data/*` en el filtro de archivos del preset de exportación.
