# Desenha as folhas do Artificer, do corvo mecânico e do robozinho, no traço do
# Tiny Swords (poucas cores, cabeça grande, contorno azul-escuro de 2 px).
# Rodar na pasta do projeto: python tools/gerar_artificer.py   (precisa de Pillow e numpy)
from math import cos, sin, pi, radians
from PIL import Image, ImageDraw
import numpy as np

CORES = {
    'navy': (22, 28, 46), 'cab1': (255, 250, 226), 'cab2': (239, 225, 171), 'cab3': (213, 181, 131), 'cab4': (151, 123, 107),
    'pele1': (244, 200, 156), 'pele2': (213, 150, 112), 'ver1': (214, 78, 60), 'ver2': (158, 48, 54),
    'cou1': (176, 112, 70), 'cou2': (128, 78, 58), 'cou3': (88, 56, 54), 'pano1': (88, 98, 116), 'pano2': (60, 68, 88),
    'vid1': (236, 252, 255), 'vid2': (150, 206, 224), 'luz1': (236, 252, 255), 'luz2': (150, 226, 246), 'luz3': (86, 180, 226),
    'our1': (250, 205, 90), 'our2': (196, 138, 52), 'aco1': (206, 214, 220), 'aco2': (146, 156, 172), 'aco3': (98, 106, 128), 'fogo': (255, 140, 50),
}
# Brilho do cabelo em branco puro, como no capacete do paladino
CORES['cab1'] = (255, 255, 255)
NOMES = list(CORES)
COR = np.array([CORES[n] for n in NOMES])
ID = {n: i for i, n in enumerate(NOMES)}
Z = 4  # desenha 4x maior e pega o centro de cada pixel


def elipse(x, y, rx, ry=None, n=28):
    ry = rx if ry is None else ry
    return [(x + rx * cos(2 * pi * i / n), y + ry * sin(2 * pi * i / n)) for i in range(n)]


def linha(pontos, g):
    """Faixa de espessura g ao longo dos pontos."""
    ida, volta = [], []
    for i, (x, y) in enumerate(pontos):
        a, b = pontos[max(i - 1, 0)], pontos[min(i + 1, len(pontos) - 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        t = max((dx * dx + dy * dy) ** .5, .001)
        ida.append((x - dy / t * g / 2, y + dx / t * g / 2))
        volta.append((x + dy / t * g / 2, y - dx / t * g / 2))
    return ida + volta[::-1]


def dilata(m, n):
    for k in range(n):
        o = m.copy()
        o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]
        m = o
    return m


class Quadro:
    def __init__(self, lado=192):
        self.lado = lado
        self.px = np.full((lado, lado), -1)
        self.sombra = None

    def parte(self, formas, x=0, y=0, gira=0, ex=1, ey=1, contorno=2):
        """Formas [(cor, pontos)] viram uma peça só, com contorno em volta."""
        im = Image.new("L", (self.lado * Z, self.lado * Z), 255)
        d = ImageDraw.Draw(im)
        c, s = cos(radians(gira)), sin(radians(gira))
        for cor, pts in formas:
            q = [((x + px * ex * c - py * ey * s) * Z, (y + px * ex * s + py * ey * c) * Z) for px, py in pts]
            d.polygon(q, fill=ID[cor])
        p = np.array(im)[Z // 2::Z, Z // 2::Z].astype(int)
        m = p != 255
        if contorno:
            self.px[dilata(m, contorno)] = ID['navy']
        self.px[m] = p[m]

    def imagem(self):
        o = np.zeros((self.lado, self.lado, 4), np.uint8)
        if self.sombra:
            x, y, rx, ry = self.sombra
            Y, X = np.mgrid[:self.lado, :self.lado]
            o[((X - x) / rx) ** 2 + ((Y - y) / ry) ** 2 <= 1] = (*CORES['navy'], 80)
        m = self.px >= 0
        o[m, :3] = COR[self.px[m]]
        o[m, 3] = 255
        return Image.fromarray(o)


# ---------------------------------------------------------------- PEÇAS
def riscos(cor, linhas, g):
    """Pinceladas curtas, como as do capacete do paladino."""
    return [(cor, linha([(a, b), (c, d)], g)) for a, b, c, d in linhas]


def lente(x, y, r):
    return [('cou1', elipse(x, y, r)), ('navy', elipse(x, y, r - 1.6)), ('vid2', elipse(x, y, r - 2.4)),
            ('vid1', elipse(x - 1, y - 1.2, max(r - 4.2, 1)))]


def cabeca_lado(pisca=False):
    f = [('cab2', [(-22, 8), (-26, 1), (-21, -2), (-26, -10), (-19, -11), (-20, -20), (-11, -17), (-8, -26), (-1, -20), (7, -27), (9, -19),
                   (18, -22), (17, -13), (24, -11), (21, -3), (22, 5), (4, 14), (-14, 16), (-21, 14), (-18, 9)]),
         *riscos('cab3', [(-19, -13, -16, -17), (-10, -12, -7, -16), (12, -12, 15, -17), (4, -12, 6, -17)], 2),
         *riscos('cab1', [(-14, -11, -10, -18), (-11, -13, -8, -20), (-5, -12, -2, -18), (-2, -13, 1, -18), (2, -15, 5, -22), (8, -12, 10, -17)], 1.6),
         *riscos('navy', [(-8, -20, -10, -14), (-1, -18, -2, -13), (9, -18, 8, -13)], 1.5),
         ('cab3', [(-22, 8), (-25, 2), (-17, 1), (-13, 5), (-8, 2), (-8, 13), (-14, 16), (-20, 13), (-17, 9)]),
         ('cab4', [(-19, 13), (-18, 9), (-14, 11), (-11, 8), (-7, 10), (-6, 15), (-14, 16)]), *riscos('navy', [(-15, 15, -13, 11), (-9, 15, -8, 11)], 1.5), *riscos('cab4', [(-23, 4, -17, 5), (-20, 0, -15, 2)], 1.4),
         ('pele1', [(-6, -2), (21, -2), (22, 6), (19, 14), (12, 17), (0, 17), (-6, 11)]),
         ('pele2', [(-6, 7), (-1, 12), (10, 14), (20, 11), (19, 14), (12, 17), (0, 17)]), *riscos('pele2', [(-3, 5, 0, 6), (4, 6, 7, 4), (11, 2, 14, 4)], 1.8),
         ('pele1', elipse(-7, 7, 3.6, 4)), ('pele2', elipse(-7, 7.4, 1.7, 2.2)),
         ('cab2', [(-9, -4), (22, -4), (21, 2), (17, 0), (15, 4), (11, 0), (6, 5), (3, 0), (-2, 5), (-4, 1), (-9, 4)]),
         ('cou3', linha([(-24, -5), (-8, -8), (21, -8)], 5)), ('cou2', linha([(-23, -6), (-8, -9), (21, -9)], 2))]
    f += lente(3, -8, 6.6) + lente(16, -8, 6)
    if pisca:
        f += [('navy', [(6, 8), (11, 8), (11, 10), (6, 10)]), ('navy', [(15, 8), (19, 8), (19, 10), (15, 10)])]
    else:
        f += [('navy', [(7, 5), (10, 5), (10, 11), (7, 11)]), ('navy', [(16, 5), (19, 5), (19, 11), (16, 11)])]
    return f


def cabeca_frente():
    f = [('cab2', [(-21, 10), (-26, 4), (-22, 0), (-26, -9), (-20, -10), (-21, -20), (-12, -17), (-9, -26), (-2, -20), (5, -27), (9, -19),
                   (18, -23), (18, -13), (25, -12), (22, -2), (25, 4), (20, 10), (10, 14), (-10, 14)]),
         *riscos('cab3', [(-18, -12, -17, -16), (16, -12, 16, -17), (-5, -13, -6, -17), (11, -13, 12, -17)], 2),
         *riscos('cab1', [(-14, -12, -13, -17), (-11, -13, -10, -20), (-2, -14, -2, -18), (2, -13, 3, -19), (5, -14, 5, -22), (8, -13, 9, -17)], 1.6),
         *riscos('navy', [(-8, -19, -8, -14), (0, -19, 0, -14), (9, -19, 8, -14)], 1.5),
         ('cab3', [(-21, 10), (-25, 4), (-19, 2), (-14, 4), (-14, 12)]), ('cab3', [(20, 10), (24, 4), (19, 2), (14, 4), (14, 12)]),
         ('pele1', [(-16, -2), (16, -2), (17, 7), (13, 14), (6, 17), (-6, 17), (-13, 14), (-17, 7)]),
         ('pele2', [(-15, 11), (-6, 15), (6, 15), (15, 11), (13, 14), (6, 17), (-6, 17), (-13, 14)]),
         ('cab2', [(-18, -4), (18, -4), (18, 4), (14, 0), (10, 4), (6, 0), (2, 5), (-3, 0), (-8, 5), (-12, 0), (-18, 5)]),
         ('cou3', linha([(-23, -7), (0, -9), (23, -7)], 5)), ('cou2', linha([(-22, -8), (0, -10), (22, -8)], 2))]
    f += lente(-8, -8, 6.6) + lente(8, -8, 6.6)
    return f + [('navy', [(-8, 5), (-5, 5), (-5, 11), (-8, 11)]), ('navy', [(5, 5), (8, 5), (8, 11), (5, 11)])]


def cabeca_costas():
    return [('cab2', [(-18, 15), (-21, 9), (-26, 6), (-22, 0), (-26, -9), (-20, -10), (-21, -20), (-12, -17), (-7, -26), (-1, -20), (7, -27), (10, -19),
                      (18, -22), (18, -13), (25, -11), (22, -2), (26, 5), (20, 9), (18, 15), (12, 12), (8, 18), (2, 13), (-4, 18), (-9, 13)]),
            *riscos('cab3', [(-18, -10, -17, -15), (17, -11, 16, -16), (-4, -12, -4, -17), (11, -11, 12, -16), (-16, 1, -18, -3), (14, 1, 16, -3)], 2),
            *riscos('cab1', [(-14, -10, -13, -16), (-10, -11, -9, -19), (-1, -11, -1, -17), (3, -11, 4, -18), (6, -12, 7, -21), (-8, 4, -9, -1), (3, 4, 3, -1), (7, 3, 8, -1)], 1.6),
            *riscos('navy', [(-6, -19, -7, -12), (1, -19, 1, -12), (10, -18, 9, -12), (-11, 12, -12, 6), (-1, 12, 0, 5), (10, 11, 11, 5)], 1.5),
            ('cab3', [(-18, 15), (-21, 9), (-14, 4), (-10, 9), (-4, 4), (1, 9), (7, 4), (12, 9), (18, 4), (20, 9), (18, 15), (12, 12), (8, 18), (2, 13), (-4, 18), (-9, 13)]),
            ('cab4', [(-12, 14), (-9, 10), (-5, 15), (-1, 11), (3, 13), (8, 11), (12, 12), (8, 18), (2, 14), (-4, 18), (-9, 14)]),
            ('cou3', linha([(-23, -6), (0, -4), (23, -6)], 5)), ('cou2', linha([(-22, -7), (0, -5), (22, -7)], 2)),
            ('our2', [(-4, -7), (4, -7), (4, -1), (-4, -1)]), ('our1', [(-2.5, -6), (2.5, -6), (2.5, -4), (-2.5, -4)])]


def cabeca_topo():
    """Vista de cima, no meio da cambalhota."""
    f = [('cab2', [(-20, 8), (-25, 2), (-20, -3), (-22, -12), (-14, -12), (-11, -20), (-3, -16), (4, -21), (9, -15), (17, -17), (18, -8), (25, -5),
                   (21, 2), (24, 9), (16, 11), (12, 18), (4, 14), (-4, 19), (-9, 13), (-17, 15)]),
         *riscos('cab1', [(-12, -8, -4, -3), (-13, 1, -6, 1), (9, -11, 4, -4), (14, -2, 7, 0), (-3, -13, -2, -6), (7, 8, 5, 3)], 1.8),
         *riscos('navy', [(-9, -15, -6, -9), (15, -7, 9, -4), (-14, 7, -9, 5), (10, 9, 8, 5)], 1.5),
         ('cab3', [(-20, 8), (-12, 7), (-4, 12), (4, 8), (12, 11), (20, 5), (24, 9), (16, 11), (12, 18), (4, 14), (-4, 19), (-9, 13), (-17, 15)]),
         ('cab4', linha([(-3, -9), (0, -2), (6, 1)], 1.6)), ('cab4', linha([(0, -2), (-7, 1)], 1.6))]
    return f


def sombra_do_corpo(lado):
    """Azul-escuro sob o cachecol, atrás e embaixo, e uma luz riscada no peito."""
    x = -1 if lado else 1
    return [('navy', [(-14, -3), (14, -3), (13, 1), (0, 2.5), (-13, 1)]),
            ('navy', [(13 * x, -2), (9.5 * x, 0), (11 * x, 7), (8 * x, 12), (-6 * x, 13), (-11 * x, 14), (11 * x, 14), (15 * x, 9)])]


CORPO = {
    'lado': [('pano1', [(-12, -2), (11, -2), (14, 9), (11, 14), (-11, 14), (-15, 9)]), ('pano2', [(-12, -2), (-4, -2), (-5, 7), (7, 11), (11, 14), (-11, 14), (-15, 9)]),
             ('cou2', linha([(-9, -2), (9, 9)], 4)), ('cou1', linha([(-5, -.6), (8, 7.4)], 1.5))] + sombra_do_corpo(True) +
            [('cou3', linha([(-10, 9.5), (13, 9.5)], 4)), ('cou2', linha([(-2, 8.6), (13, 8.6)], 1.6)), ('our1', [(3, 7.5), (8, 7.5), (8, 11.5), (3, 11.5)]), ('our2', [(3, 10), (8, 10), (8, 11.5), (3, 11.5)]),
             *riscos('aco3', [(10, 2, 11.5, 6), (7, 1.6, 8, 4)], 1.4)],
    'frente': [('pano1', [(-13, -2), (13, -2), (15, 9), (11, 14), (-11, 14), (-15, 9)]), ('pano2', [(13, -2), (6, -2), (8, 8), (-8, 12), (-11, 14), (11, 14), (15, 9)]),
               ('cou2', linha([(-11, -2), (11, 8)], 4)), ('cou2', linha([(11, -2), (-11, 8)], 4)), ('cou1', linha([(-9, -2), (-1, 2)], 1.4))] + sombra_do_corpo(False) +
              [('our2', elipse(0, 3.6, 3)), ('our1', elipse(-.4, 3.2, 1.6)), ('cou3', linha([(-13, 9.5), (11, 9.5)], 4)), ('cou2', linha([(-12, 8.6), (3, 8.6)], 1.6)),
               ('our1', [(-3, 7.5), (3, 7.5), (3, 11.5), (-3, 11.5)]), ('our2', [(-3, 10), (3, 10), (3, 11.5), (-3, 11.5)]), *riscos('aco3', [(-10, 3, -11.5, 6)], 1.4)],
    'costas': [('pano1', [(-13, -2), (13, -2), (15, 9), (11, 14), (-11, 14), (-15, 9)]), ('pano2', [(13, -2), (4, -2), (6, 8), (-8, 12), (-11, 14), (11, 14), (15, 9)]),
               ('cou2', linha([(-11, -2), (11, 8)], 4)), ('cou1', linha([(-9, -1.6), (0, 2.6)], 1.4))] + sombra_do_corpo(False) +
              [('cou3', linha([(-13, 9.5), (11, 9.5)], 4)), ('cou2', linha([(-12, 8.6), (3, 8.6)], 1.6)), *riscos('aco3', [(-10, 3, -11.5, 6)], 1.4)],
}
CACHECOL = [('ver1', [(-14, -4), (14, -4), (15, 1), (9, 4), (-9, 4), (-15, 1)]), ('ver2', [(-15, 1.6), (15, 1.6), (9, 4), (-9, 4)]),
            *riscos('ver2', [(-12, -3, -7, 2), (-3, 0, 2, 3), (6, -1, 11, 2)], 1.6), *riscos('navy', [(-14, -1, -10, 3)], 1.6)]
MAO = [('cou3', elipse(0, 0, 4.6)), ('cou2', elipse(-.6, -.8, 3.7)), ('cou1', elipse(-1, -1.6, 2.1))]


def ponta(onda, comp=15):
    return [('ver1', [(0, -2), (-comp * .5, -4 + onda), (-comp, -3 - onda), (-comp - 2, 4 - onda), (-comp * .5, 3 + onda), (0, 4)]),
            ('ver2', [(0, 2), (-comp * .5, 1 + onda), (-comp - 2, 2 - onda), (-comp - 2, 4 - onda), (-comp * .5, 3 + onda), (0, 4)])]


def bota(lado=True):
    """Metade em sombra: as pernas dos outros personagens são quase silhueta."""
    if lado:
        return [('navy', [(-4, -5), (3, -5), (3, 0), (7, 1), (7, 4), (-4, 4)]), ('cou3', [(-2, -5), (3, -5), (3, 0), (6, 1), (6, 2.6), (-2, 2.6)]), ('cou2', [(0, -3), (3, -3), (3, 0), (5, 1), (5, 2), (0, 2)])]
    return [('navy', [(-4, -5), (4, -5), (5, 4), (-5, 4)]), ('cou3', [(-3, -5), (2, -5), (3, 2.6), (-4, 2.6)]), ('cou2', [(-2.6, -3), (1, -3), (1.6, 1.6), (-3, 1.6)])]


SOLA = [('cou3', elipse(0, 0, 5, 6)), ('cou2', elipse(0, -.5, 3.4, 4.2))]
ADAGA = [('luz2', [(5, -3), (18, -2.6), (23, 0), (18, 2.6), (5, 3)]), ('luz1', [(5, -1.8), (18, -1.4), (21, 0), (5, 0)]), ('luz3', [(5, 1.2), (20, 1.2), (18, 2.6), (5, 3)]),
         ('our2', [(3, -5), (6, -5), (6, 5), (3, 5)]), ('cou3', [(-4, -1.6), (3, -1.6), (3, 1.6), (-4, 1.6)])]


def adaga(q, x, y, ang):
    q.parte(ADAGA, x, y, ang)
    q.parte(MAO, x, y)


def arco(q, cx, cy, r, a0, a1, g, achata=.85):
    """Rastro azul da adaga: grosso na ponta a1, fino na a0, com riscos soltos como o da espada."""
    def faixa(cor, raio0, larg, t0=0., t1=1.):
        fora, dentro = [], []
        for i in range(31):
            u = i / 30
            t = t0 + (t1 - t0) * u
            a = radians(a0 + (a1 - a0) * t)
            e = larg * sin(pi * min(u * .72 + .04, 1))
            for lista, raio in ((fora, raio0), (dentro, raio0 - e)):
                lista.append((cx + raio * cos(a), cy + raio * sin(a) * achata))
        q.parte([(cor, fora + dentro[::-1])], contorno=0)
    faixa('luz3', r, g)
    faixa('luz2', r, g * .66, .12)
    faixa('luz1', r, g * .34, .4)
    faixa('luz2', r - g * 1.15, g * .16, .25, .8)
    faixa('luz3', r - g * 1.45, g * .12, .4, .9)


# ---------------------------------------------------------------- POSES (pé em y=128)
def boneco(vista, dy=0, dx=0, pes=((-7, 0), (6, 0)), maos=((-17, 110), (16, 111)), faca=None, atras=None, onda=0, cab=(0, 0), gcab=0, pisca=False, antes=None, depois=None, some=0):
    """maos: (de trás, da frente). faca: (mão 0 ou 1, ângulo)."""
    q = Quadro()
    q.sombra = (95.5, 128.5, 20, 6)
    X = 96 + dx
    if antes: antes(q)
    lado = vista == 'lado'

    def mao(i):
        x, y = maos[i]
        if faca and faca[0] == i: adaga(q, 96 + x, y, faca[1])
        else: q.parte(MAO, 96 + x, y)
    if vista == 'costas':
        mao(0); mao(1)
    elif lado: mao(0)
    for px, py in pes: q.parte(bota(lado), 96 + px, 124 + py)
    if lado: q.parte(ponta(onda), X - 11, 101 + dy)
    q.parte(CORPO[vista], X, 106 + dy, contorno=3)
    if vista == 'costas':
        cabec, (cx, cy) = cabeca_costas(), cab
        q.parte(CACHECOL, X, 103 + dy)
        q.parte(cabec, X + cx, 84 + dy + cy, gcab)
        q.parte([('ver1', [(-3, 0), (3, 0), (5, 11 + onda), (0, 9 + onda), (-5, 12 - onda)]), ('ver2', [(0, 4), (3, 3), (5, 11 + onda), (0, 9 + onda)])], X, 101 + dy)
    else:
        q.parte(CACHECOL, X, 103 + dy)
        q.parte(cabeca_lado(pisca) if lado else cabeca_frente(), X + cab[0], 84 + dy + cab[1], gcab)
        if lado: mao(1)
        else: mao(0); mao(1)
    if depois: depois(q)
    return q.imagem()


def parado():
    r = []
    for i, dy in enumerate([0, 1, 2, 2, 1, 0]):
        r.append(boneco('lado', dy=dy, maos=((-17, 109 + dy * .6), (17, 110 + dy * .6)), onda=[0, 1, 2, 1, 0, -1][i], pisca=i == 3))
    return r


def corrida():
    pes = [((-13, -5), (10, 0)), ((-8, -7), (4, 0)), ((2, -5), (-5, 0)), ((10, 0), (-13, -5)), ((4, 0), (-8, -7)), ((-5, 0), (2, -5))]
    dys = [0, 2, 1, 0, 2, 1]
    maos = [(14, -15), (6, -8), (-6, 6), (-15, 14), (-8, 6), (6, -6)]
    return [boneco('lado', dy=dys[i] - 2, dx=3, pes=pes[i], cab=(2, 0), gcab=4,
                   maos=((maos[i][0] - 2, 108 - abs(maos[i][0]) * .25), (maos[i][1] + 4, 110 - abs(maos[i][1]) * .25)), onda=[2, 0, -2, 2, 0, -2][i]) for i in range(6)]


def ataque_lado():
    p = [dict(dx=-2, maos=((14, 108), (-18, 104)), faca=(1, 200)), dict(dx=-4, maos=((15, 106), (-20, 94)), faca=(1, 235)),
         dict(dx=5, maos=((-15, 108), (24, 92)), faca=(1, -40), depois=lambda q: arco(q, 102, 102, 55, -150, -25, 20)),
         dict(dx=7, maos=((-16, 109), (29, 106)), faca=(1, 12), depois=lambda q: arco(q, 104, 102, 57, -100, 35, 23)),
         dict(dx=6, maos=((-16, 110), (24, 116)), faca=(1, 45), depois=lambda q: arco(q, 104, 102, 57, -15, 70, 12)),
         dict(dx=2, maos=((-16, 110), (19, 114)), faca=(1, 30))]
    pes = [((-9, 0), (8, 0)), ((-11, 0), (8, 0)), ((-13, 0), (13, 0)), ((-14, 0), (14, 0)), ((-13, 0), (13, 0)), ((-9, 0), (8, 0))]
    return [boneco('lado', pes=pes[i], cab=(p[i]['dx'] * .4, 0), onda=[0, 1, -2, -3, -1, 0][i], **p[i]) for i in range(6)]


def ataque_baixo():
    p = [dict(maos=((-17, 109), (20, 100)), faca=(1, -60)), dict(dy=-1, maos=((-17, 108), (22, 92)), faca=(1, -80)),
         dict(dy=2, maos=((-18, 106), (20, 116)), faca=(1, 50), antes=None, depois=lambda q: arco(q, 96, 106, 53, -30, 75, 19)),
         dict(dy=3, maos=((-18, 105), (2, 122)), faca=(1, 95), depois=lambda q: arco(q, 96, 106, 53, 5, 135, 22)),
         dict(dy=3, maos=((-17, 106), (-12, 119)), faca=(1, 140), depois=lambda q: arco(q, 96, 106, 53, 75, 160, 12)),
         dict(dy=1, maos=((-18, 109), (12, 114)), faca=(1, 110))]
    return [boneco('frente', **c) for c in p]


def ataque_cima():
    p = [dict(maos=((-17, 109), (20, 108)), faca=(1, 20)), dict(dy=1, maos=((-17, 108), (23, 102)), faca=(1, 0)),
         dict(dy=-1, maos=((-18, 110), (23, 84)), faca=(1, -45), antes=lambda q: arco(q, 96, 92, 57, 15, -80, 20)),
         dict(dy=-2, maos=((-18, 111), (6, 64)), faca=(1, -90), antes=lambda q: arco(q, 96, 92, 59, -20, -145, 23)),
         dict(dy=-2, maos=((-18, 110), (-18, 78)), faca=(1, -140), antes=lambda q: arco(q, 96, 92, 57, -80, -165, 12)),
         dict(maos=((-17, 109), (19, 106)), faca=(1, -20))]
    return [boneco('costas', **c) for c in p]


def bola_lado(ang, y):
    """Enrolado, girando para a frente (a direção do sprite)."""
    q = Quadro(); q.sombra = (95.5, 128.5, 19, 5.6)
    c, s = cos(radians(ang)), sin(radians(ang))
    def em(px, py): return 96 + px * c - py * s, y + px * s + py * c
    for px, py, g in ((-4, 17, 10), (7, 15, -15)): q.parte(bota(True), *em(px, py), gira=ang + g)
    q.parte(ponta(0, 13), *em(-12, -1), gira=ang)
    q.parte([('pano1', elipse(0, 0, 16, 15)), ('pano2', elipse(-3, 4, 12, 10)), ('cou2', linha([(-12, -7), (6, 12)], 4)), ('cou3', linha([(-15, 6), (2, 14)], 4))], *em(-1, 5), gira=ang)
    q.parte(CACHECOL, *em(1, -4), gira=ang + 12, ex=.9)
    q.parte(cabeca_lado(True), *em(5, -11), gira=ang + 18, ex=.88, ey=.86)
    q.parte(MAO, *em(13, 10))
    return q.imagem()


def rola_lado():
    return [boneco('lado', dy=7, dx=3, pes=((-9, 0), (6, 0)), maos=((-12, 116), (17, 118)), cab=(5, 2), gcab=14, pisca=True),
            bola_lado(60, 108), bola_lado(130, 106), bola_lado(205, 106), bola_lado(285, 107),
            boneco('lado', dy=5, dx=1, pes=((-10, 0), (9, 0)), maos=((-16, 115), (17, 114)), cab=(1, 1), gcab=-4, onda=2)]


def bola_frontal(tipo, vista):
    """Cambalhota para baixo (na nossa direção) ou para cima (de costas)."""
    q = Quadro(); q.sombra = (95.5, 128.5, 19, 5.6)
    tras = vista == 'costas'
    corpo = [('pano1', elipse(0, 0, 17, 15)), ('pano2', elipse(0, 5, 14, 9)), ('cou2', linha([(-13, -8), (13, 7)], 4)), ('cou3', linha([(-16, 6), (16, 6)], 4))]
    if tipo == 'topo':      # o alto da cabeça aponta para nós
        q.parte(bota(False), 88, 96, 180); q.parte(bota(False), 104, 96, 180)
        q.parte(corpo, 96, 105); q.parte(MAO, 78, 112); q.parte(MAO, 114, 112)
        q.parte(cabeca_topo(), 96, 110 if not tras else 106, ex=.95, ey=.9)
    elif tipo == 'virado':  # de cabeça para baixo
        q.parte(bota(False), 88, 90, 180); q.parte(bota(False), 104, 90, 180)
        q.parte(corpo, 96, 101, 180); q.parte(CACHECOL, 96, 107, 180)
        q.parte(cabeca_costas() if not tras else cabeca_frente(), 96, 115, 180, .88, .62)
        q.parte(MAO, 77, 117); q.parte(MAO, 115, 117)
    else:                   # as solas apontam para nós
        q.parte(cabeca_frente() if not tras else cabeca_costas(), 96, 96 if not tras else 98, 0, .85, .72)
        q.parte(CACHECOL, 96, 106)
        q.parte(corpo, 96, 112, 0, 1, .85)
        q.parte(MAO, 77, 112); q.parte(MAO, 115, 112)
        q.parte(SOLA, 88, 117); q.parte(SOLA, 104, 117)
    return q.imagem()


def rola_frontal(vista):
    tras = vista == 'costas'
    meio = ['solas', 'virado', 'topo'] if tras else ['topo', 'virado', 'solas']
    comeca = boneco(vista, dy=8, pes=((-8, 0), (8, 0)), maos=((-17, 118), (17, 118)), cab=(0, -1 if tras else 4))
    termina = boneco(vista, dy=6, pes=((-9, 0), (9, 0)), maos=((-18, 115), (18, 115)), cab=(0, 1))
    return [comeca] + [bola_frontal(t, vista) for t in meio] + [boneco(vista, dy=9, pes=((-8, 0), (8, 0)), maos=((-16, 119), (16, 119)), cab=(0, 3)), termina]


# ---------------------------------------------------------------- ROBÔS E ÍCONES
def corvo(asa, mergulho=0):
    """Corvo mecânico voando para a direita. asa: -1 (em cima) a 1 (embaixo)."""
    q = Quadro(64)
    g = mergulho
    a = asa * 15
    def asa_de(x, cor, cor2, menor):
        k = .85 if menor else 1
        return [(cor, [(x + 6, 0), (x - 3, a * .55 * k), (x - 13, a * k), (x - 20, a * k + 3), (x - 13, a * .75 * k + 5), (x - 14, a * .6 * k + 7), (x - 4, 6)]),
                (cor2, [(x + 2, 2), (x - 12, a * .9 * k + 2), (x - 11, a * .75 * k + 4), (x, 5)])]
    q.parte(asa_de(4, 'aco3', 'pano2', True), 34, 31, g)
    q.parte([('pano2', [(-10, -2), (-21, -5), (-19, -1), (-23, 1), (-18, 3), (-9, 4)]), ('aco3', linha([(-10, 1), (-18, 0)], 1.6))], 33, 33, g)
    q.parte([('pano1', elipse(0, 0, 12, 7.5)), ('pano2', elipse(-2, 3, 10, 4)), ('cou3', linha([(-3, -7), (-4, 7)], 2.4)),
             ('our2', elipse(3, 1, 3.6)), ('our1', elipse(3, 1, 2.2)), ('luz2', elipse(3, 1, 1.1))], 33, 33, g)
    q.parte([('our2', [(5, -3), (13, 0), (5, 3)]), ('our1', [(5, -2.4), (11, 0), (5, .4)]), ('pano1', elipse(0, 0, 7, 6.6)), ('aco3', [(-6, -4), (0, -7), (5, -4), (-2, -2)]),
             ('ver2', elipse(2, -.5, 3.1)), ('ver1', elipse(2, -.5, 2.1)), ('cab1', [(1, -2), (3, -2), (3, 0), (1, 0)])], 45, 27, g)
    q.parte(asa_de(0, 'aco2', 'aco3', False), 33, 30, g)
    q.parte([('our1', elipse(0, 0, 1.8))], 34, 31, contorno=1)
    return q.imagem()


def robo(passo=0, recuo=0, clarao=0, some=1.0):
    """Robozinho de lata com canhão, virado para a direita."""
    q = Quadro(64)
    q.sombra = (32, 55, 13, 4)
    y = [0, -1, 0, -1][passo]
    for px, py in (((-6, 0), (6, -2)), ((-6, 0), (6, 0)), ((-6, -2), (6, 0)), ((-6, 0), (6, 0)))[passo]:
        q.parte([('aco3', [(-3, -5), (3, -5), (4, 2), (-3, 2)]), ('cou3', [(-3, 0), (5, 0), (5, 2), (-3, 2)])], 32 + px, 52 + py)
    q.parte([('cou3', linha([(0, 0), (0, -9)], 1.6)), ('ver1', elipse(0, -10, 2.6))], 28, 22 + y, contorno=1)
    q.parte([('cou1', [(-11, -10), (10, -10), (12, -6), (12, 7), (9, 10), (-10, 10), (-13, 7), (-13, -6)]), ('cou2', [(-13, 1), (12, 1), (12, 7), (9, 10), (-10, 10), (-13, 7)]),
             ('our2', linha([(-13, 1), (12, 1)], 2.4)), ('our1', elipse(-9, 6, 1.2)), ('our1', elipse(0, 6, 1.2)), ('our1', elipse(8, 6, 1.2)), ('cab3', [(-10, -9), (-2, -9), (-4, -7), (-11, -7)])], 32, 36 + y)
    q.parte([('our2', elipse(0, 0, 6)), ('navy', elipse(0, 0, 4.4)), ('luz3', elipse(0, 0, 3.4)), ('luz1', elipse(-1, -1, 1.5))], 37, 32 + y, contorno=1)
    q.parte([('aco2', [(-5, -3), (9, -3), (9, 3), (-5, 3)]), ('aco1', [(-5, -2.4), (9, -2.4), (9, -.8), (-5, -.8)]), ('aco3', [(8, -4), (12, -4), (12, 4), (8, 4)])], 43 - recuo, 42 + y)
    if clarao:
        q.parte([('luz3', elipse(0, 0, 6, 5)), ('luz1', elipse(-1, 0, 3.4, 3))], 58, 42 + y, contorno=0)
    return q.imagem()


def disparo():
    q = Quadro(32)
    q.parte([('luz3', [(-12, 0), (-3, -4), (6, -4), (10, 0), (6, 4), (-3, 4)]), ('luz2', [(-9, 0), (-2, -3), (5, -3), (9, 0), (5, 3), (-2, 3)]), ('luz1', [(-3, 0), (1, -2), (5, -1.5), (7, 0), (5, 1.5), (1, 2)])], 16, 16, contorno=1)
    return q.imagem()


def icone_adaga(fogo=False):
    q = Quadro(64)
    troca = {'luz1': 'cab1', 'luz2': 'our1', 'luz3': 'fogo'} if fogo else {}
    if fogo:
        q.parte([('fogo', [(-2, 10), (-10, 0), (-7, -8), (-3, -4), (-2, -16), (5, -8), (9, -14), (12, 0), (6, 10)]), ('our1', [(0, 8), (-5, 0), (-2, -3), (1, -9), (4, -3), (8, -5), (7, 3), (4, 8)])], 39, 25)
    q.parte([(troca.get(c, c), p) for c, p in ADAGA], 19, 45, -45, 2, 2)
    return q.imagem()


def icone_robo():
    return robo(0)


def folha(linhas, lado, arquivo):
    o = Image.new("RGBA", (max(len(l) for l in linhas) * lado, len(linhas) * lado))
    for j, l in enumerate(linhas):
        for i, im in enumerate(l): o.paste(im, (i * lado, j * lado))
    o.save(arquivo)


if __name__ == "__main__":
    folha([parado(), corrida(), ataque_lado(), ataque_baixo(), ataque_cima(), rola_lado(), rola_frontal('frente'), rola_frontal('costas')], 192, "Player/artificer.png")
    voo = [corvo(a) for a in (-1, -.3, .7, .2)]
    folha([voo + [corvo(-.75, 22), corvo(-.5, 22)]], 64, "Misc/corvo_mecanico.png")
    folha([[robo(i) for i in range(4)] + [robo(1, 4, 1), robo(1, 2)]], 64, "Misc/robozinho.png")
    disparo().save("Misc/disparo_robo.png")
    icone_adaga().save("UI/icons/adaga.png")
    icone_adaga(True).save("UI/icons/itens/adaga_flamejante.png")
    icone_robo().save("UI/icons/robozinho.png")
