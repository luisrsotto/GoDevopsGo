"""
Limpia un sprite sheet en JPG que tiene el fondo cuadriculado "pintado"
(el clásico gris/blanco de transparencia, pero como píxeles reales).

Uso:
    python tools/limpiar_sprites.py ENTRADA.jpeg SALIDA.png --cols 8 --filas 4 --escala 0.5

Cómo funciona (simple):
  1. Corta la imagen en una grilla de cols x filas celdas.
  2. En cada celda hace un "relleno con balde" (flood fill) desde los bordes,
     pasando solo por píxeles grises claros (el cuadriculado). Esos quedan
     transparentes. El personaje tiene contorno oscuro, así que el relleno no
     entra adentro de él.
  3. Borra manchitas sueltas que hayan quedado del fondo.
  4. Centra cada dibujo en su cuadro (pies alineados) para que no tiemble.
  5. Achica cada celda (vecino más cercano, para que siga pareciendo pixel art)
     y arma un PNG nuevo con todas las celdas del mismo tamaño.
"""
import argparse
from collections import deque
from PIL import Image


def es_fondo(r, g, b, umbral_luz, umbral_sat):
    return min(r, g, b) >= umbral_luz and (max(r, g, b) - min(r, g, b)) <= umbral_sat


def limpiar_celda(celda, umbral_luz, umbral_sat):
    celda = celda.convert("RGBA")
    w, h = celda.size
    px = celda.load()
    visto = bytearray(w * h)
    cola = deque()
    for x in range(w):
        cola.append((x, 0)); cola.append((x, h - 1))
    for y in range(h):
        cola.append((0, y)); cola.append((w - 1, y))
    while cola:
        x, y = cola.popleft()
        i = y * w + x
        if visto[i]:
            continue
        visto[i] = 1
        r, g, b, _ = px[x, y]
        if not es_fondo(r, g, b, umbral_luz, umbral_sat):
            continue
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not visto[ny * w + nx]:
                cola.append((nx, ny))
    return quedarse_con_lo_grande(celda)


def quedarse_con_lo_grande(celda, minimo=400):
    """Borra manchitas sueltas (restos del fondo) más chicas que `minimo` píxeles."""
    w, h = celda.size
    px = celda.load()
    visto = bytearray(w * h)
    for sy in range(h):
        for sx in range(w):
            if visto[sy * w + sx] or px[sx, sy][3] == 0:
                continue
            grupo, cola = [], deque([(sx, sy)])
            visto[sy * w + sx] = 1
            while cola:
                x, y = cola.popleft()
                grupo.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not visto[ny * w + nx] and px[nx, ny][3] != 0:
                        visto[ny * w + nx] = 1
                        cola.append((nx, ny))
            if len(grupo) < minimo:
                for x, y in grupo:
                    px[x, y] = (0, 0, 0, 0)
    return celda


def centrar(celda, margen_abajo=6):
    """Mueve el dibujo para que quede centrado en X y con los pies a la misma altura.
    Si no, al animar el personaje "tiembla" de un cuadro a otro."""
    caja = celda.getbbox()
    if not caja:
        return celda
    w, h = celda.size
    dibujo = celda.crop(caja)
    nueva = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    x = (w - dibujo.width) // 2
    y = h - margen_abajo - dibujo.height
    nueva.paste(dibujo, (x, y))
    return nueva


def main():
    p = argparse.ArgumentParser()
    p.add_argument("entrada")
    p.add_argument("salida")
    p.add_argument("--cols", type=int, default=8)
    p.add_argument("--filas", type=int, default=4)
    p.add_argument("--escala", type=float, default=0.5)
    p.add_argument("--luz", type=int, default=125, help="qué tan claro debe ser el fondo")
    p.add_argument("--sat", type=int, default=22, help="qué tan gris debe ser el fondo")
    a = p.parse_args()

    img = Image.open(a.entrada).convert("RGB")
    W, H = img.size
    cw, ch = W / a.cols, H / a.filas
    out_w, out_h = round(cw * a.escala), round(ch * a.escala)
    hoja = Image.new("RGBA", (out_w * a.cols, out_h * a.filas), (0, 0, 0, 0))
    for fila in range(a.filas):
        for col in range(a.cols):
            caja = (round(col * cw), round(fila * ch), round((col + 1) * cw), round((fila + 1) * ch))
            celda = centrar(limpiar_celda(img.crop(caja), a.luz, a.sat))
            celda = celda.resize((out_w, out_h), Image.NEAREST)
            hoja.paste(celda, (col * out_w, fila * out_h))
    hoja.save(a.salida)
    print(f"Listo: {a.salida}  ({a.cols}x{a.filas} cuadros de {out_w}x{out_h} px)")


if __name__ == "__main__":
    main()
