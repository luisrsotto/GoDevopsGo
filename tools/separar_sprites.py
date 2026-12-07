"""
Separa una hoja de sprites DESORDENADA (hecha con IA, con el fondo cuadriculado
pintado y los dibujos sin grilla pareja) y arma una hoja prolija de 8x4 cuadros
de 64x72, igual a la que usa el juego (assets/sprites/gonzalo.png).

Se usa en dos pasos:

  1) Ver qué figuras encontró, numeradas:
       python tools/separar_sprites.py contacto arte_fuente/hoja.jpeg vista.png
     Abrís vista.png y anotás qué números son de cada personaje y dirección.

  2) Armar la hoja de un personaje con esos números:
       python tools/separar_sprites.py armar arte_fuente/hoja.jpeg assets/sprites/susana.png \
           --abajo 33,34,35,36,37,38,39,40 --costado 15,16,17,18 --arriba 27,28,30,32

     - abajo:   mirando a la cámara           -> fila 0
     - costado: mirando a la IZQUIERDA        -> fila 1 (el juego lo espeja para la derecha)
     - arriba:  de espaldas                   -> fila 3
     La fila 2 se llena con el costado espejado (mirando a la derecha).
     Si das menos de 8 cuadros, se repiten en orden hasta completar 8.
     Con --espejar-costado se dan vuelta los de costado (si la IA los dibujó
     mirando a la derecha).

Necesita: pip install pillow numpy scipy

Cómo funciona (simple):
  - "Fondo" = píxeles grises claros (el cuadriculado) conectados con el borde
    de la imagen. Todo lo demás es figura.
  - Cada mancha de figura grande es un sprite. Se numeran por renglón y de
    izquierda a derecha.
  - Se achican con la MISMA escala todos (así un personaje no queda más grande
    que otro) y se ponen centrados con los pies a la misma altura.
"""
import argparse

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ANCHO, ALTO = 64, 72
CUADROS = 8
MARGEN_ABAJO = 3          # píxeles libres debajo de los pies (igual que gonzalo.png)
AREA_MINIMA = 3000        # manchas más chicas se ignoran (restos del fondo)
ALTO_RENGLON = 150        # para agrupar figuras del mismo renglón al numerarlas


def encontrar_figuras(img, luz=125, sat=22):
    """Devuelve (mascara_figura, lista de cajas (y0, x0, y1, x1)) ordenadas."""
    px = np.asarray(img.convert("RGB")).astype(int)
    minimo, maximo = px.min(2), px.max(2)
    gris_claro = (minimo >= luz) & ((maximo - minimo) <= sat)

    # Solo es fondo lo gris claro que toca el borde (los lentes, por ejemplo,
    # también son gris claro pero están adentro del contorno negro).
    grupos, _ = ndimage.label(gris_claro)
    del_borde = np.unique(np.concatenate([grupos[0], grupos[-1], grupos[:, 0], grupos[:, -1]]))
    fondo = np.isin(grupos, del_borde[del_borde != 0])
    figura = ~fondo

    # "Apertura": borra hilitos finos que unen figuras vecinas o quedaron del fondo.
    limpia = ndimage.binary_opening(figura, iterations=2)
    manchas, _ = ndimage.label(limpia)
    cajas = []
    for i, zona in enumerate(ndimage.find_objects(manchas)):
        if zona is None or (manchas[zona] == i + 1).sum() < AREA_MINIMA:
            continue
        cajas.append((zona[0].start, zona[1].start, zona[0].stop, zona[1].stop))
    cajas.sort(key=lambda c: (c[0] // ALTO_RENGLON, c[1]))
    return figura, cajas


def recortar(img, figura, caja):
    """Recorta una figura con su transparencia."""
    y0, x0, y1, x1 = caja
    rgba = img.convert("RGBA").crop((x0, y0, x1, y1))
    alfa = Image.fromarray((figura[y0:y1, x0:x1] * 255).astype("uint8"))
    rgba.putalpha(alfa)
    return rgba.crop(rgba.getbbox())


def a_cuadro(sprite, escala, espejar=False):
    """Achica el sprite y lo pone en un cuadro de 64x72 con los pies abajo."""
    w = max(1, round(sprite.width * escala))
    h = max(1, round(sprite.height * escala))
    chico = sprite.resize((w, h), Image.NEAREST)  # NEAREST = sigue pareciendo pixel art
    if espejar:
        chico = chico.transpose(Image.FLIP_LEFT_RIGHT)
    cuadro = Image.new("RGBA", (ANCHO, ALTO), (0, 0, 0, 0))
    cuadro.paste(chico, ((ANCHO - w) // 2, ALTO - MARGEN_ABAJO - h), chico)
    return cuadro


def completar(numeros):
    """[1,2,3] -> [1,2,3,1,2,3,1,2] (repite hasta tener 8)."""
    return [numeros[i % len(numeros)] for i in range(CUADROS)]


def lista(texto):
    return [int(n) for n in texto.split(",")]


def cmd_contacto(a):
    img = Image.open(a.entrada)
    figura, cajas = encontrar_figuras(img)
    columnas, cw, ch = 11, 150, 280
    filas = (len(cajas) + columnas - 1) // columnas
    hoja = Image.new("RGB", (columnas * cw, filas * ch), (40, 40, 50))
    lapiz = ImageDraw.Draw(hoja)
    for n, caja in enumerate(cajas):
        x, y = (n % columnas) * cw, (n // columnas) * ch
        sprite = recortar(img, figura, caja)
        sprite.thumbnail((cw - 10, ch - 30))
        hoja.paste(sprite, (x + 5, y + 25), sprite)
        lapiz.text((x + 5, y + 5), str(n), fill=(255, 255, 0))
    hoja.save(a.salida)
    print(f"Encontré {len(cajas)} figuras. Mirá {a.salida}")


def cmd_armar(a):
    img = Image.open(a.entrada)
    figura, cajas = encontrar_figuras(img)
    sprites = [recortar(img, figura, c) for c in cajas]

    # La escala sale de una figura de referencia: "esta figura tiene que medir
    # tantos píxeles de alto". Así todos los personajes quedan proporcionados.
    escala = a.alto_ref / sprites[a.ref].height
    print(f"Escala: {escala:.3f}")

    filas = [
        [(n, False) for n in completar(lista(a.abajo))],
        [(n, a.espejar_costado) for n in completar(lista(a.costado))],
        [(n, not a.espejar_costado) for n in completar(lista(a.costado))],
        [(n, False) for n in completar(lista(a.arriba))],
    ]
    hoja = Image.new("RGBA", (ANCHO * CUADROS, ALTO * 4), (0, 0, 0, 0))
    for f, fila in enumerate(filas):
        for c, (n, espejar) in enumerate(fila):
            hoja.paste(a_cuadro(sprites[n], escala, espejar), (c * ANCHO, f * ALTO))
    hoja.save(a.salida)
    print(f"Listo: {a.salida}")


def main():
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="modo", required=True)

    c = sub.add_parser("contacto", help="genera una vista con las figuras numeradas")
    c.add_argument("entrada")
    c.add_argument("salida")
    c.set_defaults(func=cmd_contacto)

    r = sub.add_parser("armar", help="arma la hoja 8x4 de un personaje")
    r.add_argument("entrada")
    r.add_argument("salida")
    r.add_argument("--abajo", required=True)
    r.add_argument("--costado", required=True)
    r.add_argument("--arriba", required=True)
    r.add_argument("--espejar-costado", action="store_true")
    r.add_argument("--ref", type=int, default=0, help="número de la figura de referencia para la escala")
    r.add_argument("--alto-ref", type=int, default=54, help="cuántos píxeles debe medir la de referencia")
    r.set_defaults(func=cmd_armar)

    a = p.parse_args()
    a.func(a)


if __name__ == "__main__":
    main()
