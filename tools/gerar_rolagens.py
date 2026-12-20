# Desenha as cambalhotas do paladino e do arqueiro (de lado, de frente e de
# costas), o anjo dourado e os ícones das habilidades. Usa as mesmas ferramentas
# de desenho do Artificer.
# Rodar na pasta do projeto: python tools/gerar_rolagens.py   (precisa de Pillow e numpy)
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_artificer as g
from gerar_artificer import Quadro, elipse, linha, riscos, folha, cos, sin, radians
import numpy as np

# Cores da facção amarela do jogo: metal = cab1 a cab4, pano = oliva
g.CORES.update({'oli1': (220, 223, 113), 'oli2': (179, 166, 69), 'oli3': (111, 90, 72), 'fum1': (226, 230, 236), 'fum2': (176, 184, 198), 'fum3': (124, 132, 152)})
g.NOMES[:] = list(g.CORES)
g.COR = np.array([g.CORES[n] for n in g.NOMES])
g.ID.update({n: i for i, n in enumerate(g.NOMES)})

ESTRELA = [(0, -10), (1.8, -2.2), (9, 0), (1.8, 2.2), (0, 10), (-1.8, 2.2), (-9, 0), (-1.8, -2.2)]


def movido(pts, dx, dy, ex=1, ey=1):
    return [(x * ex + dx, y * ey + dy) for x, y in pts]


# ---------------------------------------------------------------- PALADINO
def elmo(vista):
    f = [('cab2', [(-9, -18), (8, -18), (13, -12), (16, -2), (15, 8), (9, 14), (2, 19), (-6, 15), (-13, 9), (-16, -1), (-14, -11)]),
         ('cab3', [(-9, -18), (-5, -17), (-9, -8), (-10, 2), (-6, 11), (2, 19), (-6, 15), (-13, 9), (-16, -1), (-14, -11)]),
         ('cab4', [(-14, -11), (-12, -10), (-13, 0), (-10, 9), (-13, 9), (-16, -1)]),
         *riscos('cab1', [(-6, -17, 6, -17), (2, -11, 5, -14), (-4, -8, -3, -13), (9, -8, 11, -4)], 2)]
    if vista == 'costas':
        f += [*riscos('cab1', [(-3, -8, 4, -8), (-2, -2, 4, -3), (-3, 4, 3, 4), (-2, 10, 2, 9)], 2), *riscos('cab3', [(6, -12, 11, -9), (8, 2, 13, 0), (7, 9, 11, 7)], 1.8), *riscos('cab4', [(-6, 6, -2, 13)], 1.6)]
    else:
        f += [('navy', movido(ESTRELA, 5 if vista == 'lado' else 0, 1, .85 if vista == 'lado' else 1, 1.05)), *riscos('cab1', [(4, 14, 8, 11), (10, 5, 12, 2)], 1.6)]
    return f


def pluma():
    """Presa em (0, 0), caindo para trás."""
    return [('oli2', [(-4, 2), (-3, -6), (-8, -9), (-13, -6), (-11, -2), (-15, 1), (-21, -3), (-21, -11), (-14, -18), (-3, -19), (6, -14), (8, -5), (5, 2)]),
            ('oli1', [(-1, 2), (1, -7), (-5, -13), (-13, -14), (-6, -18), (3, -15), (7, -6), (4, 2)]), ('oli3', [(-21, -5), (-16, -7), (-11, -3), (-15, 1), (-19, 0)]),
            *riscos('navy', [(2, 0, 2, -8), (-3, -12, -9, -14)], 1.3)]


def pluma_topo():
    return [('oli2', elipse(0, 0, 11, 9)), ('oli1', elipse(1, -2, 8, 6)), ('oli3', [(-9, 3), (-3, 1), (3, 4), (-2, 8)]), *riscos('navy', [(-5, -3, 2, 1), (2, 1, 6, -2)], 1.5)]


def escudo(costas=False):
    if costas:
        return [('cab4', [(-10, -15), (10, -10), (10, 9), (0, 18), (-10, 8)]), ('cab3', [(8, -11), (10, -10), (10, 9), (0, 18), (0, 15), (8, 8)])]
    return [('cab3', [(-10, -15), (10, -10), (10, 9), (0, 18), (-10, 8)]), ('oli2', [(-10, -15), (0, -12.5), (0, 1), (-10, -1)]), ('oli2', [(0, 1), (8, 2), (8, 8), (0, 15)]),
            ('cab2', [(1, -11), (7, -9), (7, -2), (1, -3)]), *riscos('oli1', [(-8, -8, -3, -10), (-8, -4, -3, -5), (2, 7, 6, 5)], 1.8), ('cab2', [(8, -10.5), (10, -10), (10, 9), (8, 10)])]


def espada():
    """Segurada em (0, 0), com a lâmina para a direita."""
    return [('cab2', [(5, -3.4), (26, -3.4), (33, 0), (26, 3.4), (5, 3.4)]), ('cab1', [(6, -2.6), (26, -2.6), (31, 0), (6, 0)]), ('cab3', [(5, 1), (29, 1.4), (26, 3.4), (5, 3.4)]),
            ('oli2', [(2, -7), (6, -7), (6, 7), (2, 7)]), ('oli1', [(2, -7), (6, -7), (6, -2), (2, -2)]), ('oli3', linha([(-7, 0), (2, 0)], 3.4))]


def corpo(rx=15, ry=10):
    return [('oli2', elipse(0, 0, rx, ry)), ('oli3', [(-rx, 0), (-rx * .7, -ry * .8), (rx * .8, -ry * .75), (rx * .2, -ry * .45), (-rx * .6, -ry * .2), (-rx * .5, ry * .6), (0, ry), (-rx * .7, ry * .7)]),
            *riscos('oli1', [(-rx * .1, 1, rx * .5, 0), (0, ry * .45, rx * .4, ry * .4)], 1.8)]


PERNA = [('navy', [(-3, -6), (3, -6), (3, 0), (7, 2), (7, 4), (-3, 4)])]
PERNA_FRENTE = [('navy', [(-3, -6), (3, -6), (4, 4), (-4, 4)])]
SOLA = [('navy', elipse(0, 0, 4.4, 5.4)), ('oli3', elipse(0, 0, 2.6, 3.4))]
LUVA = [('cab3', elipse(0, 0, 4.2)), ('cab2', elipse(-1, -1.2, 2)), ('cab4', [(-3, 2), (3, 2), (1, 4), (-1, 4)])]


# ---------------------------------------------------------------- ARQUEIRO
def chapeu(vista):
    f = [('cab2', [(-14, 4), (-13, -7), (-7, -15), (0, -18), (8, -15), (14, -7), (15, 4)]), ('cab3', [(-14, 4), (-13, -7), (-7, -15), (-3, -17), (-8, -7), (-8, 4)]),
         *riscos('cab1', [(-4, -4, -2, -11), (0, -2, 1, -9), (4, -6, 5, -11), (9, -2, 9, -6)], 1.8),
         ('cab3', [(-25, 4), (-18, 0), (-8, 4), (6, 5), (17, 1), (24, 4), (23, 10), (12, 15), (-8, 15), (-22, 12)]), ('cab4', [(-25, 4), (-20, 2), (-18, 8), (-8, 13), (6, 14), (-8, 15), (-22, 12)]),
         *riscos('cab2', [(-8, 8, 2, 9), (8, 9, 18, 6), (-14, 5, -9, 7)], 2.2), *riscos('navy', [(-14, 2, -4, 5), (-4, 5, 10, 4.6), (10, 4.6, 16, 1)], 1.5)]
    if vista != 'costas':
        f += riscos('navy', [(4, -15, 8, -6), (8, -6, 7, 3)], 1.5)
    return f


def chapeu_topo():
    """O alto do chapéu apontado para nós: a aba inteira em volta da copa."""
    return [('cab3', elipse(0, 0, 25, 20)), ('cab4', [(-25, 2), (-18, 10), (0, 15), (18, 10), (25, 2), (20, 13), (0, 20), (-20, 13)]), *riscos('cab2', [(-18, -9, -8, -15), (8, -15, 18, -8), (-21, 0, -19, -5)], 2.2),
            ('navy', elipse(0, 0, 16, 13)), ('cab2', elipse(0, 0, 14.4, 11.4)), ('cab3', [(-14, 2), (-5, 6), (6, 6), (14, 2), (8, 10), (-8, 10)]), *riscos('cab1', [(-9, -4, -4, -2), (9, -4, 4, -2), (-1, -9, 0, -4)], 1.8), *riscos('navy', [(2, 2, 8, 8)], 1.5)]


def fita():
    return [('oli2', [(-3, 3), (-2, -5), (-7, -7), (-9, -2), (-14, 0), (-17, -5), (-16, -12), (-12, -13), (-12, -7), (-8, -12), (0, -13), (6, -8), (5, 3)]), ('oli1', [(0, 3), (1, -6), (-6, -10), (0, -12), (5, -7), (4, 3)]),
            ('oli3', [(-14, 0), (-16, -5), (-11, -4), (-9, -2)])]


def arma_arco():
    return [('oli2', linha([(-4, -24), (3, -17), (6, -7), (6, 7), (3, 17), (-4, 24)], 5)), ('oli1', linha([(2, -17), (5, -7), (5, 2)], 2)), ('cab3', linha([(-5, -24), (1, -19)], 4)), ('cab3', linha([(-5, 24), (1, 19)], 4))]


# ---------------------------------------------------------------- POSES
class Boneco:
    """Peças de um personagem: quem rola só sabe onde pôr cada uma."""
    def __init__(self, quem):
        self.pal = quem == 'paladino'
        self.alto = 0 if self.pal else 3

    def cabeca(self, q, vista, x, y, gira=0, ex=1, ey=1):
        c, s = cos(radians(gira)), sin(radians(gira))
        if vista == 'topo':
            if self.pal:
                q.parte([('cab2', elipse(0, 0, 17, 15)), ('cab3', [(-17, 2), (-8, 9), (8, 9), (17, 2), (10, 13), (-10, 13)]), *riscos('cab1', [(-12, -6, -7, -10), (7, -10, 12, -6)], 2)], x, y)
                q.parte(pluma_topo(), x, y - 1)
            else:
                q.parte(chapeu_topo(), x, y)
                q.parte(fita(), x + 2, y + 1, 20, .8, .8)
            return
        topo = -17 * ey
        q.parte(pluma() if self.pal else fita(), x - topo * s, y + topo * c, gira, ex, ey)
        q.parte(elmo(vista) if self.pal else chapeu(vista), x, y, gira, ex, ey)

    def arma(self, q, x, y, gira):
        if self.pal:
            q.parte(espada(), x, y, gira)
        else:
            q.parte([('cab1', linha([(-5, -23), (-5, 23)], 1))], x, y, gira, contorno=0)
            q.parte(arma_arco(), x, y, gira)
        q.parte(LUVA, x, y)

    def mao_livre(self, q, x, y, gira=0, costas=False, ex=1, ey=1):
        if self.pal: q.parte(escudo(costas), x, y, gira, ex, ey)
        else: q.parte(LUVA, x, y)


def agachado(b, vista, baixa=7, gira=0, dx=0):
    q = Quadro()
    q.sombra = (96, 129, 19.5, 6.5)
    X = 96 + dx
    tras = vista == 'costas'
    lado = vista == 'lado'
    if tras:
        b.arma(q, X - 22, 110, 200 if b.pal else 180)
        b.mao_livre(q, X + 18, 110, 0, True)
    for px in (-7, 6): q.parte(PERNA if lado else PERNA_FRENTE, 96 + px, 125)
    q.parte(corpo(15, 9), X, 111 + baixa * .5)
    b.cabeca(q, vista, X + (3 if lado else 0), 91 + baixa + b.alto, gira)
    if not tras:
        b.mao_livre(q, X - 19, 111 + baixa * .4)
        b.arma(q, X + 20, 115, -50 if b.pal else 0)
    return q.imagem()


def bola_lado(b, ang, y):
    q = Quadro()
    q.sombra = (96, 129, 19.5, 6)
    c, s = cos(radians(ang)), sin(radians(ang))

    def em(px, py): return 96 + px * c - py * s, y + px * s + py * c
    b.arma(q, *em(13, 10), ang - 35 if b.pal else ang + 10)
    for px, py, gi in ((-5, 18, 15), (6, 17, -20)): q.parte(PERNA, *em(px, py), gira=ang + gi)
    q.parte(corpo(15, 12), *em(-1, 7), gira=ang)
    b.cabeca(q, 'lado', *em(3, -7 + b.alto), gira=ang + 14, ex=.94, ey=.92)
    b.mao_livre(q, *em(-11, 9), gira=ang, ex=.8, ey=.8)
    return q.imagem()


def bola_frontal(b, tipo, vista):
    q = Quadro()
    q.sombra = (96, 129, 19.5, 6)
    tras = vista == 'costas'
    # Rolando para baixo a arma fica à direita; de costas, à esquerda
    m = -1 if tras else 1

    def gira(ang): return 180 - ang if tras else ang
    # No quadro virado de ponta-cabeça vemos o outro lado do corpo
    if tipo == 'topo':
        q.parte(PERNA_FRENTE, 88, 91, 180); q.parte(PERNA_FRENTE, 104, 91, 180)
        q.parte(corpo(16, 13), 96, 101)
        b.arma(q, 96 + 21 * m, 112, gira(-20 if b.pal else 12))
        b.mao_livre(q, 96 - 21 * m, 111, 0, tras, .85, .7)
        b.cabeca(q, 'topo', 96, 109)
    elif tipo == 'virado':
        q.parte(PERNA_FRENTE, 88, 87, 180); q.parte(PERNA_FRENTE, 104, 87, 180)
        q.parte(corpo(15, 11), 96, 96, 180)
        b.cabeca(q, 'frente' if tras else 'costas', 96, 112, 180, .95, .8)
        b.arma(q, 96 + 20 * m, 111, gira(20 if b.pal else 10))
        b.mao_livre(q, 96 - 20 * m, 109, 180, not tras, .85, .8)
    else:
        b.cabeca(q, vista, 96, 98 + b.alto, 0, .95, .82)
        b.arma(q, 96 + 21 * m, 110, gira(-60 if b.pal else 0))
        b.mao_livre(q, 96 - 21 * m, 110, 0, tras, .85, .85)
        q.parte(corpo(16, 11), 96, 114)
        q.parte(SOLA, 88, 119); q.parte(SOLA, 104, 119)
    return q.imagem()


def rolagens(quem):
    b = Boneco(quem)
    lado = [agachado(b, 'lado', 8, 14, 3), bola_lado(b, 60, 107), bola_lado(b, 130, 106), bola_lado(b, 205, 106), bola_lado(b, 285, 107), agachado(b, 'lado', 5, -4, 1)]
    linhas = [lado]
    for vista in ('frente', 'costas'):
        meio = ['solas', 'virado', 'topo'] if vista == 'costas' else ['topo', 'virado', 'solas']
        linhas.append([agachado(b, vista, 8)] + [bola_frontal(b, t, vista) for t in meio] + [agachado(b, vista, 9), agachado(b, vista, 5)])
    return linhas


# ---------------------------------------------------------------- ANJO E ÍCONES
def anjo(asa, ataque=False):
    """Anjinho dourado com espada de luz, voltado para a direita."""
    q = Quadro(64)
    a = asa * 9

    def asa_de(x, y, k):
        return [('cab2', [(2, 2), (-6, -6 + a * .5), (-18, -9 + a), (-21, -3 + a), (-18, 0 + a * .9), (-19, 4 + a * .8), (-14, 5 + a * .6), (-13, 8 + a * .5), (-4, 8)]),
                ('cab1', [(0, 1), (-7, -4 + a * .5), (-17, -7 + a), (-19, -4 + a), (-9, 0 + a * .5), (-2, 4)])]
    q.parte(asa_de(0, 0, 1), 31, 33, 12 if ataque else 0)
    q.parte([('our1', [(-5, -4), (5, -4), (8, 10), (3, 13), (-3, 11), (-8, 13)]), ('our2', [(-5, -4), (-1, -4), (-3, 6), (2, 11), (-3, 11), (-8, 13)]), ('cab1', linha([(2, -2), (4, 6)], 1.6))], 34, 39, 18 if ataque else 0)
    q.parte([('our1', elipse(0, 0, 8.4, 8)), ('our2', [(-8, 0), (-4, -6), (-4, 3), (0, 8), (-6, 6)]), ('cab1', elipse(1, -4, 3, 1.6)), ('pele1', [(0, -2), (8, -2), (8, 3), (5, 7), (0, 5)]), ('navy', [(4, -1), (6, -1), (6, 3), (4, 3)])], 36, 27)
    q.parte([('our1', elipse(0, 0, 8, 2.8)), ('navy', elipse(0, 0, 5, 1))], 36, 14, contorno=1)
    q.parte([('cab1', [(3, -2), (15, -1.6), (19, 0), (15, 1.6), (3, 2)]), ('our1', [(3, .6), (17, .8), (15, 1.8), (3, 2)]), ('our2', [(1, -4), (3.4, -4), (3.4, 4), (1, 4)])], 42, 38, 8 if ataque else -55, contorno=1)
    return q.imagem()


def icone_fumaca():
    q = Quadro(64)
    q.parte([('fum2', elipse(-12, 6, 13, 12)), ('fum2', elipse(13, 7, 12, 11)), ('fum2', elipse(0, -8, 15, 14)), ('fum3', elipse(0, 12, 20, 8)), ('fum1', elipse(-4, -11, 9, 8)), ('fum1', elipse(-15, 3, 6, 5)), ('fum1', elipse(12, 3, 6, 5)), *riscos('fum3', [(3, -3, 9, -7), (-8, 8, -3, 5)], 2.4)], 32, 32)
    q.parte([('our1', [(0, -6), (1.8, -1.8), (6, 0), (1.8, 1.8), (0, 6), (-1.8, 1.8), (-6, 0), (-1.8, -1.8)])], 50, 13, contorno=1)
    return q.imagem()


FRASCO = [('cou2', [(-5, -19), (5, -19), (5, -13), (-5, -13)]), ('vid2', [(-4, -13), (4, -13), (5, -6), (13, 3), (13, 12), (8, 17), (-8, 17), (-13, 12), (-13, 3), (-5, -6)]),
          ('cou3', [(-12, 4), (12, 4), (12, 12), (7, 16), (-7, 16), (-12, 12)]), ('our2', [(-12, 4), (12, 4), (12, 7), (-12, 7)]), ('vid1', linha([(-7, -2), (-9, 5)], 2))]


def frasco():
    q = Quadro(32)
    q.parte(FRASCO, 16, 17, 0, .68, .68, contorno=1)
    return q.imagem()


def icone_oleo():
    q = Quadro(64)
    q.parte([('fogo', [(-12, 10), (-17, -2), (-11, -10), (-8, -4), (-3, -20), (6, -8), (11, -16), (17, 0), (12, 10)]), ('our1', [(-7, 8), (-10, 0), (-5, -3), (-1, -11), (4, -2), (9, -6), (9, 3), (6, 8)])], 32, 24)
    q.parte(FRASCO, 32, 40, 0, 1.05, 1.05)
    return q.imagem()


if __name__ == "__main__":
    for quem in ("paladino", "arqueiro"):
        folha(rolagens(quem), 192, "Player/rolagem_%s.png" % quem)
    folha([[anjo(a) for a in (-1, -.2, .8, .2)] + [anjo(-.8, True), anjo(-.5, True)]], 64, "Misc/anjo.png")
    frasco().save("Misc/frasco_oleo.png")
    anjo(-1).save("UI/icons/anjo.png")
    icone_fumaca().save("UI/icons/fumaca.png")
    icone_oleo().save("UI/icons/oleo.png")
