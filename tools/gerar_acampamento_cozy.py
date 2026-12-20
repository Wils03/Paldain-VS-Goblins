"""Fogueira do acampamento a partir do Tiny Neighbors (PtDesigns, CC0).
Rodar na pasta do projeto. O original fica em Addons/TinyNeighbors; a saída,
reduzida e com a paleta e o contorno do Tiny Swords, em Acampamento/enfeites.
"""
import os
import numpy as np
from PIL import Image

TN = "Addons/TinyNeighbors"
TS = "Addons/Tiny Swords/"
FONTES_PALETA = ["Factions/Knights/Buildings/House/House_Red.png", "Factions/Knights/Buildings/House/House_Blue.png",
                 "Resources/Trees/Tree.png", "Deco/17.png", "Deco/18.png", "Deco/13.png", "Terrain/Ground/Tilemap_Flat.png"]
CONTORNO = (38, 34, 48)


def paleta():
    cores = []
    for arquivo in FONTES_PALETA:
        a = np.array(Image.open(TS + arquivo).convert("RGBA")).reshape(-1, 4)
        cores.append(a[a[:, 3] > 200][:, :3])
    cores = np.unique(np.concatenate(cores), axis=0)
    return Image.fromarray(cores.reshape(1, -1, 3).astype(np.uint8)).quantize(64)


def no_estilo(im):
    rgb = np.array(im.convert("RGB").quantize(palette=paleta(), dither=Image.Dither.NONE).convert("RGB"))
    cheio = np.array(im)[:, :, 3] > 110
    out = np.zeros((im.height + 2, im.width + 2, 4), np.uint8)
    out[1:-1, 1:-1, :3] = rgb
    out[1:-1, 1:-1, 3] = cheio * 255
    m = np.zeros(out.shape[:2], bool)
    m[1:-1, 1:-1] = cheio
    vizinho = np.zeros_like(m)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        vizinho |= np.roll(np.roll(m, dy, 0), dx, 1)
    out[vizinho & ~m] = (*CONTORNO, 255)
    return Image.fromarray(out)


def reduzir(im, altura):
    im = im.convert("RGBA")
    im = im.crop(im.getbbox())
    escala = altura / im.height
    return im.resize((max(1, round(im.width * escala)), altura), Image.LANCZOS)


if __name__ == "__main__":
    os.makedirs("Acampamento/enfeites", exist_ok=True)
    no_estilo(reduzir(Image.open(f"{TN}/garden/16_pebble_campfire_cold.png"), 40)).save("Acampamento/enfeites/fogueira.png")
