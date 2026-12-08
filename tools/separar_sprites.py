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
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ANCHO, ALTO = 64, 72
CUADROS = 8
MARGEN_ABAJO = 3          # píxeles libres debajo de los pies (igual que gonzalo.png)
AREA_MINIMA = 3000        # manchas más chicas se ignoran (restos del fondo)
ALTO_RENGLON = 150        # para agrupar figuras del mismo renglón al numerarlas


def fondo_gris(px, luz=125, sat=22):
    """Método "gris": es fondo todo lo gris claro. Anda bien con personajes y
    objetos grises (tachos, archiveros), pero se come lo blanco (papeles,
    heladera) y deja las sombras."""
    minimo, maximo = px.min(2), px.max(2)
    return (minimo >= luz) & ((maximo - minimo) <= sat)


def fondo_bandas(px, sat=22):
    """Método "bandas": es fondo solo lo que tiene los dos grises exactos del
    cuadriculado (≈140 y ≈215 de brillo) o su versión oscurecida por una sombra
    (≈100). Lo blanco (≈240) y el gris de la heladera (≈190) quedan como figura."""
    brillo = px.mean(2)
    gris = (px.max(2) - px.min(2)) <= sat
    en_bandas = ((brillo >= 85) & (brillo <= 162)) | ((brillo >= 196) & (brillo <= 226))
    # El JPG deja una rayita de grises intermedios entre cuadradito y cuadradito:
    # el "cierre" (closing) la tapa para que el fondo quede todo conectado.
    return ndimage.binary_closing(gris & en_bandas, iterations=1)


def fondo_contorno(px, oscuro=80):
    """Método "contorno": en vez de buscar el fondo, busca el CONTORNO negro de
    cada figura y la rellena por dentro. Sirve cuando la ropa es blanca o gris
    clara (camisas) y se confunde con el cuadriculado. Fondo = lo de afuera."""
    borde = px.mean(2) < oscuro
    # Cerramos huequitos del contorno que deja el JPG, así el relleno no se escapa.
    borde = ndimage.binary_closing(borde, iterations=2)
    relleno = ndimage.binary_fill_holes(borde)
    return ~relleno


METODOS = {"gris": fondo_gris, "bandas": fondo_bandas, "contorno": fondo_contorno}


def encontrar_figuras(img, metodo="gris"):
    """Devuelve (mascara_figura, lista de cajas (y0, x0, y1, x1)) ordenadas."""
    px = np.asarray(img.convert("RGB")).astype(int)
    candidato = METODOS[metodo](px)

    # Solo es fondo lo que toca el borde (los lentes, por ejemplo, también son
    # gris claro pero están adentro del contorno negro). Miramos unos píxeles
    # adentro porque el "cierre" deja el borde mismo de la imagen vacío.
    grupos, _ = ndimage.label(candidato)
    m = 3
    del_borde = np.unique(np.concatenate([grupos[m], grupos[-1 - m], grupos[:, m], grupos[:, -1 - m]]))
    fondo = np.isin(grupos, del_borde[del_borde != 0])
    figura = ~fondo

    # "Apertura": borra hilitos finos que unen figuras vecinas o quedaron del fondo.
    limpia = ndimage.binary_opening(figura, iterations=2)
    manchas, _ = ndimage.label(limpia)
    cajas = []
    for i, zona in enumerate(ndimage.find_objects(manchas)):
        if zona is None or (manchas[zona] == i + 1).sum() < AREA_MINIMA:
            continue
        cajas.append((zona[0].start, zona[1].start, zona[0].stop, zona[1].stop, i + 1))
    cajas.sort(key=lambda c: (c[0] // ALTO_RENGLON, c[1]))
    return figura, manchas, cajas


def recortar(img, figura, manchas, caja):
    """Recorta una figura con su transparencia. Se queda solo con SU mancha
    (agrandada un poquito para recuperar el borde fino que borró la apertura),
    así no se cuelan restos de fondo o de figuras vecinas que caen en la caja."""
    y0, x0, y1, x1, numero = caja
    rgba = img.convert("RGBA").crop((x0, y0, x1, y1))
    propia = ndimage.binary_dilation(manchas[y0:y1, x0:x1] == numero, iterations=3)
    mascara = figura[y0:y1, x0:x1] & propia
    # Si quedaron pedacitos sueltos (cuadraditos de fondo), nos quedamos solo
    # con los trozos que miden al menos un 5% del trozo más grande.
    trozos, cuantos = ndimage.label(mascara)
    if cuantos > 1:
        tamanos = ndimage.sum(mascara, trozos, range(1, cuantos + 1))
        grandes = [i + 1 for i, t in enumerate(tamanos) if t >= 0.05 * tamanos.max()]
        mascara = np.isin(trozos, grandes)
    alfa = Image.fromarray((mascara * 255).astype("uint8"))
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
    figura, manchas, cajas = encontrar_figuras(img, a.fondo)
    columnas, cw, ch = 11, 150, 280
    filas = (len(cajas) + columnas - 1) // columnas
    hoja = Image.new("RGB", (columnas * cw, filas * ch), (40, 40, 50))
    lapiz = ImageDraw.Draw(hoja)
    for n, caja in enumerate(cajas):
        x, y = (n % columnas) * cw, (n // columnas) * ch
        sprite = recortar(img, figura, manchas, caja)
        sprite.thumbnail((cw - 10, ch - 30))
        hoja.paste(sprite, (x + 5, y + 25), sprite)
        lapiz.text((x + 5, y + 5), str(n), fill=(255, 255, 0))
    hoja.save(a.salida)
    print(f"Encontré {len(cajas)} figuras. Mirá {a.salida}")


def cmd_armar(a):
    img = Image.open(a.entrada)
    figura, manchas, cajas = encontrar_figuras(img, a.fondo)
    sprites = [recortar(img, figura, manchas, c) for c in cajas]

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


def cmd_receta(a):
    """Saca muchos objetos sueltos de una hoja según una receta JSON.
    Cada entrada de "objetos" dice: número (de la vista de contacto con ese
    método de fondo), nombre del PNG, y el tamaño final en el juego (alto o ancho).
    Las entradas de "pisos" se recortan como cuadrado lleno (sin transparencia)."""
    receta = json.loads(Path(a.receta).read_text(encoding="utf-8"))
    img = Image.open(receta["entrada"])
    carpeta = Path(receta["carpeta"])
    carpeta.mkdir(parents=True, exist_ok=True)
    figuras = {}  # cacheamos el resultado de cada método de fondo

    for obj in receta.get("objetos", []):
        metodo = obj.get("fondo", "gris")
        if metodo not in figuras:
            figuras[metodo] = encontrar_figuras(img, metodo)
        figura, manchas, cajas = figuras[metodo]
        sprite = recortar(img, figura, manchas, cajas[obj["numero"]])
        if "alto" in obj:
            escala = obj["alto"] / sprite.height
        else:
            escala = obj["ancho"] / sprite.width
        w, h = max(1, round(sprite.width * escala)), max(1, round(sprite.height * escala))
        sprite = sprite.resize((w, h), Image.NEAREST)
        # "borrar" (opcional): rectángulos [x0, y0, x1, y1] en píxeles del
        # resultado que se vuelven transparentes, para limpiar algún resto a mano.
        for zona in obj.get("borrar", []):
            sprite.paste((0, 0, 0, 0), tuple(zona))
        sprite.save(carpeta / f"{obj['nombre']}.png")
        print(f"  {obj['nombre']}.png  {w}x{h}")

    for piso in receta.get("pisos", []):
        _, _, cajas = figuras.setdefault("bandas", encontrar_figuras(img, "bandas"))
        y0, x0, y1, x1, _ = cajas[piso["numero"]]
        m = piso.get("recorte", 12)  # comemos un poco del borde, que viene sucio
        x0, y0, x1, y1 = x0 + m, y0 + m, x1 - m, y1 - m
        # "parte" (opcional) = qué pedazo usar, en fracciones: [izq, arriba, der, abajo].
        # Sirve para esquivar una mancha que, repetida, se notaría como patrón.
        fx0, fy0, fx1, fy1 = piso.get("parte", [0, 0, 1, 1])
        ancho, alto = x1 - x0, y1 - y0
        caja = (x0 + fx0 * ancho, y0 + fy0 * alto, x0 + fx1 * ancho, y0 + fy1 * alto)
        cuadro = img.convert("RGB").crop(tuple(round(v) for v in caja))
        # BOX promedia los píxeles: para una textura de piso queda mejor que NEAREST.
        cuadro.resize((piso["tam"], piso["tam"]), Image.BOX).save(carpeta / f"{piso['nombre']}.png")
        print(f"  {piso['nombre']}.png  {piso['tam']}x{piso['tam']}")
    print(f"Listo: {carpeta}")


def main():
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="modo", required=True)

    c = sub.add_parser("contacto", help="genera una vista con las figuras numeradas")
    c.add_argument("entrada")
    c.add_argument("salida")
    c.add_argument("--fondo", choices=list(METODOS), default="gris")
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
    r.add_argument("--fondo", choices=list(METODOS), default="gris")
    r.set_defaults(func=cmd_armar)

    o = sub.add_parser("receta", help="saca objetos sueltos y pisos según un JSON")
    o.add_argument("receta")
    o.set_defaults(func=cmd_receta)

    a = p.parse_args()
    a.func(a)


if __name__ == "__main__":
    main()
