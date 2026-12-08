# Go devops go — contexto
Juego 2D pixel art top-down 3/4 para PC (Windows), objetivo Steam. Estudio: Devops Studio.
Motor: Godot 4.x + GDScript. Repo: github.com/luisrsotto/GoDevopsGo (privado).
Soy programador pero nuevo en videojuegos: explicame el código en castellano simple y comentá en castellano.

## Concepto
Sos un devops que intenta irse de la oficina. Si te cruzás un usuario, te hace una pregunta
informática real de opción múltiple con tiempo; si errás, se reinicia el nivel.
César el Polaco (el jefe) es el jefe final de cada nivel: no quiere que te vayas.

## Personajes
- Gonzalo: pelado, lentes, camisa a cuadros roja, mochila. Corre más rápido (10 s para contestar).
- Susana: pelo castaño largo, lentes, misma camisa y mochila. Más tiempo para contestar (16 s).
Valores ajustables.

## Niveles (por tema de preguntas)
1 soporte de equipos, 2 conectividad, 3 SQL, 4 Python, 5 servidores/servicios, 6 Kubernetes.
Mapas chicos de oficina retro (cubículos, CRTs, dispensers, plantas). Más usuarios por nivel, dificultad alta.

## Carta de amenaza
Pasar un nivel con ≥1 pregunta acertada da una carta (ej. "vi tu contraseña impresa en el monitor")
que saltea la pregunta de un usuario. Máximo 1, un solo uso, se conserva entre niveles,
no sirve contra usuarios fijos ni contra César.

La historia completa y los personajes están en docs/historia.md.

## Estado actual (prototipo)
- Gonzalo camina en 4 direcciones (WASD/flechas); Tab cambia a Susana; R reinicia.
- Mapa desde texto: data/mapas/nivel_1.txt (# pared, E escritorio, U usuario, S salida).
- Preguntas: data/preguntas/nivel_1.json (12 de soporte).
- tools/limpiar_sprites.py saca el fondo cuadriculado de sprites hechos con IA.
- Usuarios con sprite propio (assets/sprites/usuarios/: pelado, violeta, lentes, auriculares).

## Próximos pasos
Sprite de Susana, menú de selección de personaje, César el Polaco en la salida.
Después: murmullo de usuarios al hablar (sintetizado), música, portada "GO DEVOPS GO!!!".
