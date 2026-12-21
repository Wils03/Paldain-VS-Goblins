"""Recorta a folha de arte do acampamento feita pelo Wilson (rodar na pasta do projeto).

Entrada: tools/arte_acampamento/folha.webp (fundo escuro liso) e, como guia,
montagem.webp (o acampamento montado). Cada peça é recortada pelo retângulo,
o fundo vira transparente (a parte escura ligada à borda do retângulo) e a peça
é reduzida para a escala do jogo. Saída: Acampamento/sitio/<nome>.png e as
folhas das plantas (canteiros com cada estágio).
"""
import os
from collections import deque
import numpy as np
from PIL import Image, ImageEnhance

FOLHA = "tools/arte_acampamento/folha.webp"
SAIDA = "Acampamento/sitio"
ESCALA = 0.84
FUNDO = np.array([31, 31, 36])
TOLERANCIA = 16

#nome: retângulo (x0, y0, x1, y1) na folha
PECAS = {
    "casa": (33, 0, 515, 331), "galpao": (525, 133, 674, 280),
    "pinheiro_duplo": (681, 48, 851, 251), "pinheiro": (849, 48, 983, 239), "pinheiro_grande": (37, 313, 172, 503),
    "pinheiro_trio": (349, 349, 495, 503), "pinheiro_medio": (177, 381, 263, 506), "pinheiro_pequeno": (274, 429, 327, 507),
    "moita_grande": (679, 249, 755, 315), "pedras": (768, 277, 827, 307), "folhagem": (916, 266, 971, 319),
    "lago_pequeno": (541, 313, 643, 386), "lago": (750, 352, 979, 507), "planta_1": (686, 327, 744, 376),
    "planta_2": (769, 323, 823, 375), "capim": (858, 321, 895, 357), "moita_1": (533, 396, 594, 447),
    "planta_3": (613, 392, 679, 447), "planta_4": (686, 386, 745, 443), "moita_2": (533, 453, 607, 506),
    "moita_3": (617, 465, 671, 507), "planta_5": (689, 454, 743, 507),
    "cerca_longa": (57, 517, 407, 571), "cerca": (109, 709, 273, 763), "cerca_curta": (317, 709, 407, 763),
    "pedras_trilha_1": (481, 526, 539, 583), "pedras_trilha_2": (481, 585, 539, 643),
    "pedras_trilha_3": (481, 645, 540, 702), "pedras_trilha_4": (481, 704, 539, 759),
    "placa": (549, 525, 623, 623), "espantalho": (645, 526, 707, 607), "bancada": (719, 525, 827, 603),
    "barris": (888, 532, 975, 584), "broto": (825, 597, 857, 629), "cesta": (893, 593, 927, 631),
    "saco": (932, 584, 975, 635), "tronco_1": (641, 636, 708, 687), "tronco_2": (746, 635, 813, 687),
    "carrinho": (818, 635, 901, 694), "tronco_pequeno": (567, 649, 611, 683), "regador": (930, 651, 969, 691),
    "caixote_frutas": (557, 713, 595, 754), "caixote_uvas": (613, 709, 663, 755), "caixote_cenouras": (670, 705, 723, 755),
    "caixote_verduras": (725, 705, 776, 755), "cesta_frutas": (789, 711, 828, 753), "cesta_verduras": (849, 709, 895, 754),
    "mato": (928, 717, 960, 747), "moita_4": (693, 781, 748, 819), "mato_2": (777, 786, 809, 817),
    "cogumelo": (853, 781, 889, 819), "abobora_1": (919, 773, 971, 823), "abobora_2": (842, 855, 899, 899),
    "abobora_3": (913, 849, 966, 899), "pedra": (845, 929, 895, 967), "cogumelos": (920, 935, 963, 967),
}
#Canteiros (terra com a planta), de onde saem os estágios
CANTEIROS = {
    "milho": (49, 796, 184, 907), "nabo": (200, 837, 334, 907), "nabo_folhas": (349, 833, 483, 907),
    "abobora": (541, 761, 676, 829), "cenoura": (541, 829, 676, 906), "cenoura_nova": (692, 837, 823, 906),
    "milho_broto": (49, 919, 184, 979), "nabo_novo": (541, 916, 675, 979), "verduras": (689, 918, 823, 979),
    "broto_pequeno": (201, 920, 333, 979), "broto": (349, 920, 483, 979),
}
#Estágios de cada semente do jogo (0 a 3). "trigo" é o id antigo: aparece como milho
ESTAGIOS = {
    "trigo": ["broto_pequeno", "milho_broto", "milho", "milho"],
    "cenoura": ["broto_pequeno", "verduras", "cenoura_nova", "cenoura"],
    "pimenta": ["broto", "nabo_novo", "nabo_folhas", "nabo"],
}
ORDEM = ["trigo", "cenoura", "pimenta"]
#Colheita de cada semente, recortada do canteiro pronto (a terra em volta sai)
COLHEITA = {"trigo": (85, 796, 150, 856), "cenoura": (592, 829, 642, 893), "pimenta": (238, 840, 298, 884)}
SACO = "saco"
QUADRO = (120, 96)


def recortar(folha, caixa):
    pedaco = folha[caixa[1]:caixa[3], caixa[0]:caixa[2]].astype(int)
    h, w = pedaco.shape[:2]
    perto = np.abs(pedaco - FUNDO).sum(2) < TOLERANCIA
    fundo = np.zeros((h, w), bool)
    fila = deque()
    for y in range(h):
        for x in (0, w - 1):
            if perto[y, x] and not fundo[y, x]:
                fundo[y, x] = True; fila.append((y, x))
    for x in range(w):
        for y in (0, h - 1):
            if perto[y, x] and not fundo[y, x]:
                fundo[y, x] = True; fila.append((y, x))
    while fila:
        y, x = fila.popleft()
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < h and 0 <= nx < w and perto[ny, nx] and not fundo[ny, nx]:
                fundo[ny, nx] = True; fila.append((ny, nx))
    rgba = np.dstack([pedaco, np.where(fundo, 0, 255)]).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA")
    return im.crop(im.getbbox())


def reduzir(im):
    im = im.resize((max(1, round(im.width * ESCALA)), max(1, round(im.height * ESCALA))), Image.LANCZOS)
    a = np.array(im)
    a[:, :, 3] = np.where(a[:, :, 3] >= 128, 255, 0)
    return Image.fromarray(a)


def canteiro_vazio(folha):
    """O canteiro do broto sem o broto: as colunas da planta recebem colunas de
    terra do lado (a terra do canteiro é quase igual na horizontal)."""
    im = np.array(recortar(folha, CANTEIROS["broto"]))
    w = im.shape[1]
    r, g, b, a = [im[:, :, i].astype(int) for i in range(4)]
    planta = (a > 0) & ((g > r + 8) | ((g > 90) & (b < g)))
    colunas = np.nonzero(planta.sum(0) >= 5)[0]
    colunas = colunas[(colunas > 10) & (colunas < w - 10)]
    c0, c1 = colunas.min() - 3, colunas.max() + 4
    passo = c1 - c0 + 4
    origem = im.copy()
    for x in range(c0, c1):
        de = x - passo if x - passo >= 8 else x + passo
        im[:, x] = origem[:, de]
    vazio = Image.fromarray(im)
    return vazio.crop(vazio.getbbox())


def sem_terra(folha, caixa):
    """Recorte sem fundo e sem a terra marrom do canteiro."""
    a = np.array(recortar(folha, caixa))
    r, g, b = [a[:, :, i].astype(int) for i in range(3)]
    terra = (r > g) & (g >= b - 5) & (r < 165) & (r - b < 95) & (g < 110)
    escuro = (r + g + b) < 150
    #Contorno escuro só fica colado na planta
    planta = (a[:, :, 3] > 0) & ~terra & ~escuro
    perto = planta.copy()
    for _ in range(2):
        perto = perto | np.roll(perto, 1, 0) | np.roll(perto, -1, 0) | np.roll(perto, 1, 1) | np.roll(perto, -1, 1)
    a[:, :, 3] = np.where(planta | (escuro & perto & (a[:, :, 3] > 0)), 255, 0)
    im = Image.fromarray(a)
    return im.crop(im.getbbox())


def icone(im, lado):
    escala = lado / max(im.width, im.height)
    im = im.resize((max(1, round(im.width * escala)), max(1, round(im.height * escala))), Image.LANCZOS)
    a = np.array(im)
    a[:, :, 3] = np.where(a[:, :, 3] >= 128, 255, 0)
    return Image.fromarray(a)


def itens(folha):
    """Ícones de 32: sacos de semente (0-2), colheitas (3-5) e pratos (6-9, da arte própria)."""
    folha_itens = Image.new("RGBA", (320, 32))
    antigo = Image.open("Acampamento/itens.png").convert("RGBA")
    folha_itens.alpha_composite(antigo.crop((192, 0, 320, 32)), (192, 0))
    saco = icone(recortar(folha, PECAS[SACO]), 26)
    for i, id in enumerate(ORDEM):
        colheita = sem_terra(folha, COLHEITA[id])
        folha_itens.alpha_composite(saco, (i * 32 + 1, 32 - saco.height))
        mini = icone(colheita, 16)
        folha_itens.alpha_composite(mini, (i * 32 + 31 - mini.width, 32 - mini.height))
        grande = icone(colheita, 30)
        folha_itens.alpha_composite(grande, ((3 + i) * 32 + (32 - grande.width) // 2, 32 - grande.height))
    folha_itens.save(f"{SAIDA}/itens.png")


def no_quadro(im):
    q = Image.new("RGBA", QUADRO)
    q.alpha_composite(im, ((QUADRO[0] - im.width) // 2, QUADRO[1] - im.height))
    return q


#Peças que vêm com pedacinhos de outras coisas da folha na beirada do retângulo
#(a casa trazia a ponta de um broto embaixo do barril): fica só o que for grande
SEM_SOLTOS = {"casa": 200}


def sem_soltos(im, minimo):
    """Apaga as manchas soltas com menos de 'minimo' pixels."""
    a = np.array(im)
    opaco = a[:, :, 3] > 0
    h, w = opaco.shape
    visto = np.zeros_like(opaco)
    for y0, x0 in zip(*np.nonzero(opaco)):
        if visto[y0, x0]:
            continue
        fila = deque([(y0, x0)]); visto[y0, x0] = True; mancha = []
        while fila:
            y, x = fila.popleft(); mancha.append((y, x))
            for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= ny < h and 0 <= nx < w and opaco[ny, nx] and not visto[ny, nx]:
                    visto[ny, nx] = True; fila.append((ny, nx))
        if len(mancha) < minimo:
            for y, x in mancha:
                a[y, x] = 0
    return Image.fromarray(a, "RGBA")


def main():
    folha = np.array(Image.open(FOLHA).convert("RGB"))
    os.makedirs(SAIDA, exist_ok=True)
    for nome, caixa in PECAS.items():
        im = reduzir(recortar(folha, caixa))
        if nome in SEM_SOLTOS:
            im = sem_soltos(im, SEM_SOLTOS[nome])
        im.save(f"{SAIDA}/{nome}.png")
    no_quadro(reduzir(canteiro_vazio(folha))).save(f"{SAIDA}/canteiro.png")
    plantas = Image.new("RGBA", (QUADRO[0] * 4, QUADRO[1] * 3))
    for linha, id in enumerate(ORDEM):
        for estagio, nome in enumerate(ESTAGIOS[id]):
            im = reduzir(recortar(folha, CANTEIROS[nome]))
            if estagio == 2 and nome == ESTAGIOS[id][3]:
                #Mesmo desenho do pronto: um pouco menos de cor
                im = ImageEnhance.Color(im).enhance(0.55)
            plantas.alpha_composite(no_quadro(im), (estagio * QUADRO[0], linha * QUADRO[1]))
    plantas.save(f"{SAIDA}/plantas.png")
    itens(folha)


if __name__ == "__main__":
    main()
