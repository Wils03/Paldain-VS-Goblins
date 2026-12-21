"""Gera os ícones das armas de gelo e do trovão a partir das armas flamejantes.

As chamas viram gelo (azul) ou raios (roxo e amarelo) e cada ícone ganha um
símbolo no canto: floco de neve ou raio. Rodar da pasta do projeto:
    python tools/gerar_icones_elementais.py
"""
import colorsys
from PIL import Image

PASTA = 'UI/icons/itens/'
ARMAS = ['espada', 'arco', 'adaga']

#Do mais escuro ao mais claro
RAMPAS = {
    'gelo': [(30, 70, 160), (55, 125, 215), (110, 185, 240), (200, 235, 255)],
    'trovao': [(60, 30, 120), (110, 60, 190), (165, 110, 235), (255, 230, 90)],
}

FLOCO = [
    '.....#.....',
    '...#.#.#...',
    '....###....',
    '.#...#...#.',
    '..#..#..#..',
    '###########',
    '..#..#..#..',
    '.#...#...#.',
    '....###....',
    '...#.#.#...',
    '.....#.....',
]
RAIO = [
    '....#####',
    '...#####.',
    '...####..',
    '..####...',
    '..#######',
    '.#######.',
    '....###..',
    '...###...',
    '...##....',
    '..##.....',
    '.#.......',
]
CORES_SIMBOLO = {'gelo': (235, 250, 255), 'trovao': (255, 230, 60)}
CONTORNO = (20, 22, 38)


def eh_chama(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    #Laranja e vermelho bem saturados (o fogo); o cabo amarelo-claro fica
    return s > 0.45 and v > 0.65 and (h < 0.13 or h > 0.95)


def recolorir(im, rampa):
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0 or not eh_chama(r, g, b): continue
            v = (0.3 * r + 0.59 * g + 0.11 * b) / 255
            i = min(int((v - 0.3) / 0.7 * len(rampa)), len(rampa) - 1)
            px[x, y] = rampa[i] + (a,)


def carimbar(im, desenho, cor):
    """Símbolo no canto de baixo à direita, com contorno escuro."""
    alt, larg = len(desenho), len(desenho[0])
    x0, y0 = im.width - larg - 3, im.height - alt - 3
    px = im.load()
    cheio = {(x, y) for y, linha in enumerate(desenho) for x, c in enumerate(linha) if c == '#'}
    for x, y in cheio:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if (x + dx, y + dy) not in cheio:
                    px[x0 + x + dx, y0 + y + dy] = CONTORNO + (255,)
    for x, y in cheio:
        px[x0 + x, y0 + y] = cor + (255,)


for elemento, simbolo in (('gelo', FLOCO), ('trovao', RAIO)):
    for arma in ARMAS:
        im = Image.open(PASTA + arma + '_flamejante.png').convert('RGBA')
        recolorir(im, RAMPAS[elemento])
        carimbar(im, simbolo, CORES_SIMBOLO[elemento])
        sufixo = '_de_gelo' if elemento == 'gelo' else '_do_trovao'
        im.save(PASTA + arma + sufixo + '.png')
        print('ok', arma + sufixo)
