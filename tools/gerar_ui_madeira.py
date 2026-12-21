"""Gera a placa e os botões de madeira com cantoneiras de metal do menu.

Arte própria (desenhada aqui em pixel art), então pode ir para o repositório.
Saída em UI/madeira/: texturas para StyleBoxTexture em 9 partes (as bordas
ficam fixas e o meio se repete).
    placa.png ............ moldura de madeira com pergaminho por dentro (margem 34)
    botao.png ............ tábua de madeira (margem 22)
    botao_foco.png ....... mais clara (mouse em cima / foco)
    botao_apertado.png ... mais escura e afundada
Rodar da pasta do projeto: python tools/gerar_ui_madeira.py
"""
import os
import random
from PIL import Image, ImageDraw

PASTA = 'UI/madeira/'
CONTORNO = (38, 22, 12)
MADEIRA = [(96, 56, 28), (124, 76, 40), (150, 96, 52), (176, 118, 66), (198, 142, 84)]
PERGAMINHO = (238, 218, 176)
PERGAMINHO_ESCURO = (218, 190, 140)
METAL = [(52, 54, 62), (96, 100, 110), (140, 146, 156), (196, 202, 210)]
MARGEM_PLACA = 34
MARGEM_BOTAO = 22


def madeira(im, caixa, sorte, clareia=0):
    """Tábuas na horizontal com veios, luz em cima e sombra embaixo."""
    x0, y0, x1, y1 = caixa
    px = im.load()
    def cor(i):
        r, g, b = MADEIRA[max(0, min(len(MADEIRA) - 1, i))]
        return (min(255, r + clareia), min(255, g + clareia), min(255, b + clareia), 255)
    for y in range(y0, y1):
        for x in range(x0, x1):
            px[x, y] = cor(2)
    #Veios: riscos mais escuros e mais claros
    for _ in range((x1 - x0) * (y1 - y0) // 60):
        y = sorte.randrange(y0, y1)
        x = sorte.randrange(x0, x1)
        comp = sorte.randrange(4, 14)
        tom = 1 if sorte.random() < 0.6 else 3
        for k in range(comp):
            if x + k < x1:
                px[x + k, y] = cor(tom)
    for x in range(x0, x1):
        px[x, y0] = cor(4)
        if y0 + 1 < y1: px[x, y0 + 1] = cor(3)
        px[x, y1 - 1] = cor(0)
        if y1 - 2 >= y0: px[x, y1 - 2] = cor(1)
    for y in range(y0, y1):
        px[x0, y] = cor(3)
        px[x1 - 1, y] = cor(1)


def cantoneira(im, x, y, lado, vira_x, vira_y):
    """Cantoneira de metal em L com dois rebites."""
    d = ImageDraw.Draw(im)
    espessura = max(5, lado // 3)
    def ponto(px, py):
        return (x + (lado - 1 - px if vira_x else px), y + (lado - 1 - py if vira_y else py))
    for py in range(lado):
        for pxx in range(lado):
            if pxx < espessura or py < espessura:
                borda = pxx == 0 or py == 0 or pxx == lado - 1 or py == lado - 1 or \
                    (pxx >= espessura and py == espessura - 1) or (py >= espessura and pxx == espessura - 1)
                if borda:
                    c = METAL[0]
                elif pxx == 1 or py == 1:
                    c = METAL[3]
                else:
                    c = METAL[2] if (pxx + py) % 7 else METAL[1]
                d.point(ponto(pxx, py), fill=c + (255,))
    for rx, ry in [(espessura // 2, lado - espessura // 2 - 2), (lado - espessura // 2 - 2, espessura // 2)]:
        for ox, oy, c in [(0, 0, METAL[3]), (1, 0, METAL[2]), (0, 1, METAL[2]), (1, 1, METAL[0])]:
            d.point(ponto(rx + ox, ry + oy), fill=c + (255,))


def placa():
    lado = 128
    sorte = random.Random(3)
    im = Image.new('RGBA', (lado, lado), (0, 0, 0, 0))
    madeira(im, (1, 1, lado - 1, lado - 1), sorte)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, lado - 1, lado - 1), outline=CONTORNO + (255,))
    #Pergaminho por dentro, com borda escura e manchas
    m = 16
    d.rectangle((m - 2, m - 2, lado - m + 1, lado - m + 1), fill=CONTORNO + (255,))
    d.rectangle((m - 1, m - 1, lado - m, lado - m), fill=MADEIRA[1] + (255,))
    d.rectangle((m, m, lado - m - 1, lado - m - 1), fill=PERGAMINHO + (255,))
    px = im.load()
    for y in range(m, lado - m):
        for x in range(m, lado - m):
            borda = min(x - m, y - m, lado - m - 1 - x, lado - m - 1 - y)
            if borda < 3 or sorte.random() < 0.05:
                px[x, y] = PERGAMINHO_ESCURO + (255,)
    for (cx, cy, vx, vy) in [(0, 0, False, False), (lado - 26, 0, True, False), (0, lado - 26, False, True), (lado - 26, lado - 26, True, True)]:
        cantoneira(im, cx, cy, 26, vx, vy)
    return im


def botao(clareia=0, afunda=False):
    larg, alt = 96, 64
    sorte = random.Random(5)
    im = Image.new('RGBA', (larg, alt), (0, 0, 0, 0))
    topo = 4 if afunda else 0
    #Sombra embaixo (some quando apertado)
    if not afunda:
        ImageDraw.Draw(im).rectangle((2, 6, larg - 1, alt - 1), fill=(0, 0, 0, 90))
    madeira(im, (1, topo + 1, larg - 1, alt - 5 + topo), sorte, clareia)
    d = ImageDraw.Draw(im)
    d.rectangle((0, topo, larg - 1, alt - 5 + topo), outline=CONTORNO + (255,))
    #Moldura interna (tábua central um pouco mais escura)
    d.rectangle((6, topo + 6, larg - 7, alt - 11 + topo), outline=MADEIRA[1] + (255,))
    for (cx, cy, vx, vy) in [(0, topo, False, False), (larg - 16, topo, True, False), (0, alt - 20 + topo, False, True), (larg - 16, alt - 20 + topo, True, True)]:
        cantoneira(im, cx, cy, 16, vx, vy)
    return im


if __name__ == '__main__':
    os.makedirs(PASTA, exist_ok=True)
    placa().save(PASTA + 'placa.png')
    botao().save(PASTA + 'botao.png')
    botao(clareia=22).save(PASTA + 'botao_foco.png')
    botao(clareia=-18, afunda=True).save(PASTA + 'botao_apertado.png')
    print('ok', PASTA)
