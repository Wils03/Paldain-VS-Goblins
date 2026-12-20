# Desenha a arte do acampamento (horta, plantas, cozinha, sementes e pratos),
# no mesmo traço do Artificer (contorno azul-escuro, poucas cores).
# Rodar na pasta do projeto: python tools/gerar_acampamento.py   (precisa de Pillow e numpy)
import os
import sys
from math import cos, sin, radians

sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from PIL import Image
import gerar_artificer as g
from gerar_artificer import Quadro, elipse, linha, folha

g.CORES.update({
    'ter1': (160, 108, 70), 'ter2': (118, 76, 54), 'ter3': (80, 52, 46),
    'fol1': (150, 204, 84), 'fol2': (88, 152, 66), 'fol3': (48, 102, 64),
    'tri1': (252, 224, 120), 'tri2': (220, 168, 72), 'tri3': (164, 112, 52),
    'lar1': (252, 162, 66), 'lar2': (214, 104, 48),
    'pim1': (236, 70, 56), 'pim2': (166, 38, 48),
    'pao1': (236, 184, 108), 'pao2': (190, 124, 70),
    'pan1': (96, 102, 126), 'pan2': (64, 68, 92), 'pan3': (44, 46, 66),
    'saco1': (238, 216, 168), 'saco2': (196, 164, 116), 'vapor': (236, 240, 248),
    'cha1': (255, 236, 130), 'cha2': (255, 150, 52), 'cha3': (226, 72, 44),
    'sopa1': (250, 176, 84), 'sopa2': (220, 126, 58), 'ens1': (196, 78, 52), 'ens2': (140, 52, 46),
})
g.NOMES[:] = list(g.CORES)
g.COR = np.array([g.CORES[n] for n in g.NOMES])
g.ID.clear(); g.ID.update({n: i for i, n in enumerate(g.NOMES)})

PASTA = "Acampamento"
CULTURAS = ['trigo', 'cenoura', 'pimenta']
COR_DA_CULTURA = {'trigo': 'tri1', 'cenoura': 'lar1', 'pimenta': 'pim1'}


def folha_l(x, y, comp, ang, larg=3.2, cor='fol2'):
    """Folha comprida saindo de (x, y) no ângulo dado (0 = para cima)."""
    a = radians(ang)
    pts = []
    for t in (0, .35, .7, 1):
        pts.append((x + sin(a) * comp * t, y - cos(a) * comp * t))
    return (cor, linha(pts, larg))


def broto():
    return [folha_l(0, 0, 9, -35, 3.4, 'fol1'), folha_l(0, 0, 9, 35, 3.4, 'fol2'), folha_l(0, 0, 6, 0, 2.4, 'fol1')]


def planta(cultura, fase):
    q = Quadro(48)
    q.sombra = (24, 43, 11, 3)
    if fase == 0:
        q.parte(broto(), 24, 42)
        return q.imagem()
    if cultura == 'trigo':
        alt = [0, 14, 24, 28][fase]
        cor = 'tri2' if fase == 3 else 'fol2'
        hastes = [folha_l(dx * .5, 0, alt - abs(dx) * .5, dx * 3, 2.2, cor) for dx in (-8, -4, 0, 4, 8)]
        q.parte(hastes, 24, 43)
        if fase >= 2:
            cab = 'tri1' if fase == 3 else 'fol1'
            for dx in (-8, -4, 0, 4, 8):
                h = alt - abs(dx) * .5
                x, y = dx * .5 + sin(radians(dx * 3)) * h, -cos(radians(dx * 3)) * h
                q.parte([(cab, elipse(0, 0, 2.2, 4.6)), ('tri2' if fase == 3 else 'fol2', linha([(0, -3), (0, 3)], .9))], 24 + x, 43 + y, dx * 3, contorno=1)
    elif cultura == 'cenoura':
        n = [0, 3, 5, 6][fase]
        comp = [0, 11, 17, 19][fase]
        tufo = [folha_l(0, 0, comp * (1 - abs(i - (n - 1) / 2) * .08), (i - (n - 1) / 2) * 22, 3.6, 'fol2' if i % 2 else 'fol1') for i in range(n)]
        q.parte(tufo, 24, 38)
        if fase == 3:
            q.parte([('lar2', elipse(0, 0, 6.5, 4)), ('lar1', elipse(-1, -1, 5, 2.6))], 24, 40)
    else:
        r = [0, 7, 11, 13][fase]
        q.parte([('fol3', elipse(0, -r, r + 1, r)), ('fol2', elipse(-1, -r - 1, r - 1, r - 1.5)), ('fol1', elipse(-3, -r - 4, r * .45, r * .35))], 24, 43)
        if fase == 3:
            for x, y, ang in ((-6, -9, 20), (5, -14, -15), (7, -5, 30), (-2, -18, 0)):
                q.parte([('pim2', linha([(0, 0), (1, 4), (0, 8)], 4.4)), ('pim1', linha([(-.6, .5), (.4, 4), (-.4, 6.5)], 2.2))], 24 + x, 43 + y, ang, contorno=1)
    return q.imagem()


def saco(cultura):
    q = Quadro(32)
    q.sombra = (16, 28, 9, 2.5)
    q.parte([('saco2', [(-9, 0), (-8, -9), (-4, -13), (4, -13), (8, -9), (9, 0), (6, 3), (-6, 3)]),
             ('saco1', [(-7, -1), (-6.5, -8.5), (-3, -12), (3, -12), (5, -9), (2, -4), (-3, 0)]),
             ('saco2', [(-4, -13), (-2, -17), (2, -17), (4, -13)])], 16, 26)
    q.parte([('cou2', linha([(-4.5, -13.5), (4.5, -13.5)], 2))], 16, 26, contorno=0)
    c = COR_DA_CULTURA[cultura]
    q.parte([(c, elipse(-2, -5, 2)), (c, elipse(2.4, -3.4, 2)), (c, elipse(0, -1, 2))], 16, 26, contorno=1)
    return q.imagem()


def icone(nome):
    q = Quadro(32)
    q.sombra = (16, 28, 10, 2.5)
    if nome == 'trigo':
        q.parte([folha_l(0, 0, 18, a, 1.8, 'tri2') for a in (-30, -10, 10, 30)], 16, 28)
        for a in (-30, -10, 10, 30):
            q.parte([('tri1', elipse(0, 0, 2.2, 4.4)), ('tri2', linha([(0, -3), (0, 3)], .9))], 16 + sin(radians(a)) * 19, 28 - cos(radians(a)) * 19, a, contorno=1)
        q.parte([('cou1', linha([(-5, -6), (5, -6)], 3))], 16, 28, contorno=1)
    elif nome == 'cenoura':
        q.parte([folha_l(0, 0, 9, a, 3, 'fol2' if a else 'fol1') for a in (-30, 0, 30)], 18, 9)
        q.parte([('lar2', [(-5, -1), (5, -1), (1, 20), (-1, 20)]), ('lar1', [(-3.5, -1), (1, -1), (-.5, 15)])], 18, 9, 25)
    elif nome == 'pimenta':
        q.parte([('pim2', linha([(0, 0), (3, 7), (2, 14), (-2, 19)], 7)), ('pim1', linha([(-1, 1), (1.6, 7), (.4, 13)], 3))], 15, 7)
        q.parte([('fol2', linha([(0, 0), (2, -5)], 3)), ('fol1', elipse(0, 0, 3.4, 2))], 15, 6)
    elif nome == 'pao':
        q.parte([('pao2', elipse(0, 0, 12, 7)), ('pao1', elipse(-1, -2, 10, 5))], 16, 20)
        q.parte([('pao2', linha([(x, -5), (x + 3, 2)], 1.6)) for x in (-6, -1, 4)], 16, 20, contorno=0)
    elif nome in ('sopa', 'ensopado'):
        c1, c2 = ('sopa1', 'sopa2') if nome == 'sopa' else ('ens1', 'ens2')
        q.parte([('pan1', [(-12, -3), (12, -3), (9, 6), (-9, 6)]), ('pan2', [(-12, -3), (12, -3), (11, 0), (-11, 0)])], 16, 21)
        q.parte([(c2, elipse(0, -3, 11, 3.4)), (c1, elipse(-1, -3.6, 8, 2.2))], 16, 21, contorno=1)
        extra = 'lar1' if nome == 'sopa' else 'pim1'
        q.parte([(extra, elipse(-4, -3.5, 1.8, 1.2)), (extra, elipse(3, -3, 1.8, 1.2))], 16, 21, contorno=0)
        q.parte([('vapor', linha([(-3, -8), (-5, -12), (-3, -16)], 1.6)), ('vapor', linha([(3, -8), (1, -12), (3, -16)], 1.6))], 16, 21, contorno=0)
    elif nome == 'torta':
        q.parte([('pao2', elipse(0, 2, 13, 6)), ('pao1', elipse(0, 0, 12, 5)), ('lar2', elipse(0, 0, 8, 3)), ('lar1', elipse(-1, -.5, 5, 1.8))], 16, 19)
        q.parte([('pao2', linha([(-8, -1), (8, 1)], 1.6)), ('pao2', linha([(-8, 1.5), (8, -1.5)], 1.6))], 16, 19, contorno=0)
    return q.imagem()


def canteiro():
    q = Quadro(96)
    q.parte([('ter3', [(-44, -18), (44, -18), (46, 16), (-46, 16)]), ('ter2', [(-42, -16), (42, -16), (44, 13), (-44, 13)])], 48, 46)
    q.parte([('ter1', linha([(-38, y), (38, y)], 4)) for y in (-10, -1, 8)], 48, 46, contorno=0)
    q.parte([('ter3', linha([(-38, y + 3), (38, y + 3)], 1.4)) for y in (-10, -1, 8)], 48, 46, contorno=0)
    return q.imagem().crop((0, 24, 96, 66))


def chama(f):
    o = [0, 2, -1, 1][f]
    return [('cha3', [(-14, 0), (-12, -9 - o), (-6, -5), (-2, -15 + o), (3, -6), (8, -13 - o), (13, -4), (14, 0)]),
            ('cha2', [(-10, 0), (-8, -6), (-4, -3), (-1, -10 + o), (3, -3), (7, -8 - o), (10, 0)]),
            ('cha1', [(-5, 0), (-2, -5 + o), (1, -2), (4, -5), (6, 0)])]


def cozinha(f):
    q = Quadro(128)
    q.sombra = (64, 110, 40, 8)
    # pedras e lenha
    q.parte([('pan2', elipse(-26, 0, 8, 6)), ('pan1', elipse(-27, -1, 6, 4))], 64, 108)
    q.parte([('pan2', elipse(26, 0, 8, 6)), ('pan1', elipse(25, -1, 6, 4))], 64, 108)
    q.parte([('cou2', linha([(-18, 2), (18, -2)], 5)), ('cou1', linha([(-18, -3), (18, 3)], 5))], 64, 106)
    q.parte(chama(f), 64, 104, contorno=1)
    # caldeirão
    q.parte([('pan3', elipse(0, 0, 25, 20)), ('pan2', elipse(-2, -2, 22, 17)), ('pan1', elipse(-9, -8, 8, 5))], 64, 76)
    q.parte([('pan3', elipse(0, 0, 27, 7)), ('ens2', elipse(0, 0, 23, 5)), ('sopa2', elipse(-2, -1, 18, 3.4))], 64, 58)
    bolha = [(-8, 0), (6, -1), (0, 1), (10, 0)][f]
    q.parte([('sopa1', elipse(bolha[0], bolha[1], 2.4, 1.6))], 64, 58, contorno=0)
    # vapor subindo
    for k, x in enumerate((-10, 8)):
        dy = ((f + k * 2) % 4) * 4
        q.parte([('vapor', linha([(x, -8 - dy), (x - 4, -16 - dy), (x, -24 - dy)], 3))], 64, 54, contorno=0)
    # concha apoiada
    q.parte([('cou2', linha([(14, -6), (30, -26)], 3.4)), ('aco2', elipse(14, -4, 4, 3))], 64, 58)
    return q.imagem()


def usar():
    q = Quadro(64)
    q.parte([('cab1', elipse(0, 4, 13, 12))] + [('cab1', linha([(x, 2), (x, -16 + abs(x) * .4)], 6)) for x in (-9, -3, 3, 9)]
            + [('cab1', linha([(-12, 8), (-20, -2)], 6))], 32, 34)
    q.parte([('cab2', linha([(x, -2), (x, 4)], 1.4)) for x in (-6, 0, 6)], 32, 34, contorno=0)
    return q.imagem()


if __name__ == "__main__":
    os.makedirs(PASTA, exist_ok=True)
    folha([[planta(c, f) for f in range(4)] for c in CULTURAS], 48, f"{PASTA}/plantas.png")
    folha([[saco(c) for c in CULTURAS] + [icone(n) for n in CULTURAS + ['pao', 'sopa', 'ensopado', 'torta']]], 32, f"{PASTA}/itens.png")
    folha([[cozinha(f) for f in range(4)]], 128, f"{PASTA}/cozinha.png")
    canteiro().save(f"{PASTA}/canteiro.png")
    usar().save("UI/icons/usar.png")
