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

#Heróis na grama: cobertos com um pedaço de grama vizinho
CAIXAS = [(380, 374, 466, 474), (438, 420, 516, 510), (498, 388, 576, 482)]
#Criaturas na neve: a neve é lisa, então pinta só a silhueta (e a sombra) com
#a cor da neve em volta; o meio de cada caixa tem que cair na criatura
SILHUETAS = [
    (1094, 222, 1184, 306), (984, 250, 1080, 348),
    (1050, 556, 1150, 650), (1158, 390, 1304, 580),
]
#Partes das caixas que não são da criatura (a sombra dos pinheiros encosta no
#chifre do yeti)
NAO_APAGAR = [(1246, 390, 1304, 412)]
#Goblin em cima do gelo da beira do rio (não é neve lisa): uma elipse em
#volta, preenchida espalhando as cores de fora para dentro; o goblin do jogo
#fica bem em cima. O esqueleto de gelo pintado logo acima fica na arte (é o
#mesmo do jogo e o gelo embaixo dele não se refaz bem)
ELIPSES = [(988, 494, 1068, 572)]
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
            if any(not (r[2] < a[0] or r[0] > a[2] or r[3] < a[1] or r[1] > a[3]) for a in PROIBIDO + CAIXAS + SILHUETAS + ELIPSES):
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


def espalhar(semente, pode):
    """Pinta a partir da semente tudo o que der para alcançar dentro de pode."""
    feito = semente & pode
    while True:
        novo = feito.copy()
        novo[1:] |= feito[:-1]; novo[:-1] |= feito[1:]
        novo[:, 1:] |= feito[:, :-1]; novo[:, :-1] |= feito[:, 1:]
        novo &= pode
        if (novo == feito).all(): return feito
        feito = novo


def apagar_silhueta(im, caixa):
    x0, y0, x1, y1 = caixa
    arr = np.asarray(im.crop(caixa)).astype(np.float64)
    borda = np.concatenate([arr[0], arr[-1], arr[:, 0], arr[:, -1]])
    neve = np.median(borda, axis=0)
    #O pelo é quase da cor da neve: acha o contorno escuro e enche o que fica
    #dentro dele (o que não se alcança vindo da borda da caixa)
    contorno = np.abs(arr - neve).sum(axis=2) > 70
    contorno = np.asarray(Image.fromarray(contorno.astype(np.uint8) * 255, 'L').filter(ImageFilter.MaxFilter(5))) > 0
    for a in NAO_APAGAR:
        contorno[max(a[1] - y0, 0):a[3] - y0, max(a[0] - x0, 0):a[2] - x0] = False
    fora = np.zeros_like(contorno)
    fora[0, :] = fora[-1, :] = True
    fora[:, 0] = fora[:, -1] = True
    fora = espalhar(fora & ~contorno, ~contorno)
    #Só a mancha que contém o meio da caixa (o yeti), não a sombra de uma
    #árvore que encoste na borda
    meio = np.zeros_like(contorno)
    meio[meio.shape[0] // 2, meio.shape[1] // 2] = True
    dentro = espalhar(meio, ~fora).astype(np.uint8) * 255
    #Um pouco mais larga, com a borda suave
    mascara = Image.fromarray(dentro, 'L').filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(2))
    #Neve com um leve granulado, como o resto do chão
    sorte = np.random.default_rng(5)
    grao = sorte.normal(0, 2.0, arr.shape[:2])[:, :, None]
    cheia = np.clip(neve + grao, 0, 255).astype(np.uint8)
    im.paste(Image.fromarray(cheia, 'RGB'), (x0, y0), mascara)


def apagar_elipse(im, caixa):
    x0, y0, x1, y1 = caixa
    m = 6
    x0, y0, x1, y1 = x0 - m, y0 - m, x1 + m, y1 + m
    arr = np.asarray(im.crop((x0, y0, x1, y1))).astype(np.float64)
    buraco = Image.new('L', (x1 - x0, y1 - y0), 0)
    ImageDraw.Draw(buraco).ellipse((m, m, x1 - x0 - m, y1 - y0 - m), fill=255)
    vazio = np.asarray(buraco) > 0
    #Começa com a média da volta e vai suavizando só o buraco
    cor = arr.copy()
    cor[vazio] = arr[~vazio].mean(axis=0)
    for _ in range(1500):
        media = (np.roll(cor, 1, 0) + np.roll(cor, -1, 0) + np.roll(cor, 1, 1) + np.roll(cor, -1, 1)) / 4
        cor[vazio] = media[vazio]
    grao = np.random.default_rng(7).normal(0, 2.0, cor.shape[:2])[:, :, None]
    cor = np.clip(cor + grao, 0, 255).astype(np.uint8)
    mascara = buraco.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(2))
    im.paste(Image.fromarray(cor, 'RGB'), (x0, y0), mascara)


def preparar():
    im = Image.open(ORIGINAL).convert('RGB')
    arr = np.asarray(im).astype(np.float64)
    for caixa in CAIXAS:
        remendar(im, arr, caixa)
    for caixa in SILHUETAS:
        apagar_silhueta(im, caixa)
    for caixa in ELIPSES:
        apagar_elipse(im, caixa)
    return im


if __name__ == '__main__':
    fundo = preparar()
    fundo.save('UI/fundo_menu.png')
    print('ok UI/fundo_menu.png', fundo.size)
