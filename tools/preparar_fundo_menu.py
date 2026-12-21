"""Prepara UI/fundo_menu.png a partir da ilustração escolhida pelo Wilson
(tools/arte_menu/menu_original.webp): apaga os personagens pintados nela
(o jogo põe por cima os heróis e as criaturas de verdade, animados, em
UI/fundo_menu.gd). Em telas mais largas (celular) a arte é ampliada e corta
um pouco em cima e embaixo.

Cada personagem é coberto com um pedaço de chão vizinho (grama ou neve)
escolhido sozinho: liso, sem bordas fortes e da mesma cor da volta da caixa.
A borda do remendo é esfumada para não aparecer emenda.
Rodar da pasta do projeto: python tools/preparar_fundo_menu.py [previa.png]
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ORIGINAL = 'tools/arte_menu/menu_original.webp'

#Caixas dos personagens pintados (heróis na grama, criaturas na neve)
CAIXAS = [
    (380, 374, 466, 474), (438, 420, 516, 510), (498, 388, 576, 482),
    (1094, 222, 1184, 306), (984, 250, 1080, 348), (994, 390, 1094, 484),
    (980, 482, 1074, 582), (1050, 556, 1150, 650),
    #O yeti é grande: vai em pedaços, que acham neve lisa mais fácil
    (1158, 380, 1232, 446), (1226, 380, 1302, 446), (1158, 440, 1232, 512),
    (1226, 440, 1302, 512), (1158, 506, 1232, 578), (1226, 506, 1302, 578),
]
#Onde não pegar chão: o brasão e as próprias caixas
PROIBIDO = [(380, 50, 960, 360)]
PROCURA = 300


def escolher_pedaco(arr, caixa):
    x0, y0, x1, y1 = caixa
    w, h = x1 - x0, y1 - y0
    H, W, _ = arr.shape
    anel = np.concatenate([arr[max(0, y0 - 8):y0, x0:x1].reshape(-1, 3), arr[y1:y1 + 8, x0:x1].reshape(-1, 3),
                           arr[y0:y1, max(0, x0 - 8):x0].reshape(-1, 3), arr[y0:y1, x1:x1 + 8].reshape(-1, 3)])
    #Mediana: árvores e pedras na volta não puxam a cor
    alvo = np.median(anel, axis=0)
    cinza = arr.mean(axis=2)
    borda = np.abs(np.diff(cinza, axis=0, append=cinza[-1:])) + np.abs(np.diff(cinza, axis=1, append=cinza[:, -1:]))
    #Somas acumuladas para média e variação de cada janela
    def acumulada(a):
        return np.pad(a.cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    def soma(c, x, y):
        return c[y + h, x + w] - c[y, x + w] - c[y + h, x] + c[y, x]
    canais = [acumulada(arr[:, :, i]) for i in range(3)]
    quadrado = acumulada(cinza ** 2)
    c_cinza = acumulada(cinza)
    c_borda = acumulada(borda)
    melhor, escolha = None, None
    for y in range(max(0, y0 - PROCURA), min(H - h, y0 + PROCURA), 4):
        for x in range(max(0, x0 - PROCURA), min(W - w, x0 + PROCURA), 4):
            r = (x, y, x + w, y + h)
            if any(not (r[2] < a[0] or r[0] > a[2] or r[3] < a[1] or r[1] > a[3]) for a in PROIBIDO + CAIXAS):
                continue
            n = w * h
            media = np.array([soma(c, x, y) / n for c in canais])
            var = soma(quadrado, x, y) / n - (soma(c_cinza, x, y) / n) ** 2
            nota = np.abs(media - alvo).sum() * 2.0 + np.sqrt(max(var, 0)) * 3.0 + soma(c_borda, x, y) / n * 10.0
            if melhor is None or nota < melhor:
                melhor, escolha = nota, (x, y)
    return escolha


def remendar(im, arr, caixa):
    x0, y0, x1, y1 = caixa
    sx, sy = escolher_pedaco(arr, caixa)
    pedaco = im.crop((sx, sy, sx + x1 - x0, sy + y1 - y0))
    w, h = x1 - x0, y1 - y0
    mascara = Image.new('L', (w, h), 0)
    ImageDraw.Draw(mascara).ellipse((4, 4, w - 5, h - 5), fill=255)
    mascara = mascara.filter(ImageFilter.GaussianBlur(5))
    #Duas passadas: a segunda fecha o miolo por inteiro
    im.paste(pedaco, (x0, y0), mascara)
    miolo = Image.new('L', (w, h), 0)
    ImageDraw.Draw(miolo).ellipse((10, 10, w - 11, h - 11), fill=255)
    im.paste(pedaco, (x0, y0), miolo.filter(ImageFilter.GaussianBlur(3)))


def preparar():
    im = Image.open(ORIGINAL).convert('RGB')
    arr = np.asarray(im).astype(np.float64)
    for caixa in CAIXAS:
        remendar(im, arr, caixa)
    return im


if __name__ == '__main__':
    fundo = preparar()
    fundo.save('UI/fundo_menu.png')
    print('ok UI/fundo_menu.png', fundo.size)
