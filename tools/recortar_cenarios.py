"""Recorta as folhas dos cenários feitas pelo Wilson (rodar na pasta do projeto).

Entrada: tools/arte_outros_terrenos/ (neve: terreno, árvores, enfeites e
construções; fazenda: terreno e enfeites; coelho).
Saída: Cenarios/neve/, Cenarios/fazenda/ e Cenarios/coelho.png.

O mapa das fases usa as folhas do Tiny Swords. Cada cenário gera imagens com o
mesmo tamanho e a mesma grade (blocos de 64 px; casas e árvores com a base no
mesmo ponto), e o jogo só troca uma textura pela outra (systems/cenarios.gd).
"""
import os
from collections import deque
import numpy as np
from PIL import Image

FONTE = "tools/arte_outros_terrenos"
TS = "Addons/Tiny Swords"
SAIDA = "Cenarios"


def folha(nome):
    return np.asarray(Image.open(os.path.join(FONTE, nome)).convert("RGB"))


def sem_fundo(f, caixa, tol=16, cortar=True, fundo_cor=None):
    """Recorta a caixa e deixa transparente o fundo liso ligado à borda dela."""
    x0, y0, x1, y1 = caixa
    pedaco = f[y0:y1, x0:x1].astype(int)
    h, w = pedaco.shape[:2]
    fundo_cor = f[2, 2].astype(int) if fundo_cor is None else np.array(fundo_cor)
    perto = np.abs(pedaco - fundo_cor).sum(2) < tol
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
    im = Image.fromarray(np.dstack([pedaco, np.where(fundo, 0, 255)]).astype(np.uint8), "RGBA")
    return im.crop(im.getbbox()) if cortar else im


def redim(im, w, h):
    im = im.resize((max(1, round(w)), max(1, round(h))), Image.LANCZOS)
    a = np.array(im)
    a[:, :, 3] = np.where(a[:, :, 3] >= 128, 255, 0)
    return Image.fromarray(a)


def caixa_visivel(caminho, regiao=None):
    im = Image.open(caminho).convert("RGBA")
    if regiao: im = im.crop(regiao)
    return im.size, im.getbbox()


def no_lugar_de(peca, original, regiao=None, escala=None, ajuste="caber"):
    """Põe a peça num quadro do tamanho do original, com a base e o meio iguais."""
    tam, (bx0, by0, bx1, by1) = caixa_visivel(original, regiao)
    if escala is None:
        if ajuste == "altura": escala = (by1 - by0) / peca.height
        else: escala = min((bx1 - bx0) / peca.width, (by1 - by0) / peca.height)
    p = redim(peca, peca.width * escala, peca.height * escala)
    q = Image.new("RGBA", tam)
    q.alpha_composite(p, (round((bx0 + bx1) / 2 - p.width / 2), by1 - p.height))
    return q, escala


def grade(destino, im, coluna, linha, colunas, linhas):
    destino.alpha_composite(redim(im, colunas * 64, linhas * 64), (coluna * 64, linha * 64))


#region NEVE
def neve():
    pasta = os.path.join(SAIDA, "neve"); os.makedirs(pasta, exist_ok=True)
    t = folha("terreno bioma neve.webp")
    bloco = lambda c: sem_fundo(t, c, cortar=False)
    #Chão plano: neve no lugar da grama, gelo no lugar da areia (mesma grade do Tilemap_Flat)
    plano = Image.new("RGBA", (640, 256))
    for col, (blk, lado, faixa, canto) in ((0, ((2, 6, 309, 313), (309, 6, 411, 313), (2, 313, 309, 415), (309, 313, 411, 415))),
                                           (5, ((512, 5, 820, 313), (820, 5, 924, 313), (512, 313, 820, 415), (820, 313, 924, 415)))):
        grade(plano, bloco(blk), col, 0, 3, 3)
        grade(plano, bloco(lado), col + 3, 0, 1, 3)
        grade(plano, bloco(faixa), col, 3, 3, 1)
        grade(plano, bloco(canto), col + 3, 3, 1, 1)
    for col, caixas in ((4, [(415, 92, 441, 111), (457, 90, 508, 111)]), (9, [(925, 86, 1019, 111)])):
        x = col * 64 + 4
        for c in caixas:
            p = sem_fundo(t, c); p = redim(p, p.width * 0.5, p.height * 0.5)
            plano.alpha_composite(p, (x, 56 - p.height)); x += p.width + 2
    plano.save(os.path.join(pasta, "flat.png"))
    #Penhasco (Tilemap_Elevation): topo com neve, meio de pedra, frente de muro, degrau baixo e escada
    elev = Image.new("RGBA", (256, 512))
    for (x0, x1), col, n in (((3, 383), 0, 3), ((386, 510), 3, 1)):
        faixa = lambda y0, y1: sem_fundo(t, (x0, y0, x1, y1), cortar=False)
        grade(elev, faixa(642, 712), col, 0, n, 1)
        grade(elev, faixa(712, 772), col, 1, n, 1)
        grade(elev, faixa(712, 772), col, 2, n, 1)
        grade(elev, faixa(772, 896), col, 3, n, 1)
        grade(elev, faixa(514, 582), col, 4, n, 1)
        grade(elev, faixa(582, 641), col, 5, n, 1)
        grade(elev, faixa(896, 1024), col, 7, n, 1)
    elev.save(os.path.join(pasta, "elevation.png"))
    #Água fria: a do Tiny Swords é uma cor lisa; aqui, um azul mais frio
    Image.new("RGBA", (64, 64), (86, 141, 175, 255)).save(os.path.join(pasta, "water.png"))
    #Enfeites no lugar dos do Tiny Swords (cogumelos, pedras, moitas, plantinhas)
    d = folha("deco bioma neve.webp")
    enfeites = {1: (40, 804, 90, 864), 2: (161, 800, 223, 868), 3: (35, 929, 94, 991), 4: (31, 559, 97, 610),
                5: (143, 547, 241, 617), 6: (395, 547, 499, 620), 7: (273, 800, 367, 870), 8: (402, 800, 494, 869),
                9: (268, 924, 373, 1000), 10: (159, 929, 226, 994), 11: (161, 800, 223, 868)}
    for i, c in enfeites.items():
        no_lugar_de(sem_fundo(d, c), f"{TS}/Deco/{i:02d}.png")[0].save(os.path.join(pasta, f"deco_{i:02d}.png"))
    #Pinheiros com neve no quadro da árvore do Tiny Swords (192x192)
    a = folha("arvores bioma neve.webp")
    pinheiros = [(6, 31, 122, 244), (133, 43, 250, 244), (262, 24, 378, 244), (390, 35, 504, 244), (517, 24, 633, 244),
                 (648, 44, 758, 244), (773, 33, 890, 244), (901, 45, 1018, 244), (8, 296, 121, 496), (140, 316, 245, 496),
                 (264, 296, 376, 496), (395, 315, 501, 495), (520, 300, 633, 496), (648, 308, 759, 496), (776, 300, 890, 496),
                 (907, 314, 1013, 496)]
    for i, c in enumerate(pinheiros):
        q, _ = no_lugar_de(sem_fundo(a, (c[0] - 2, c[1] - 2, c[2] + 2, c[3] + 2)), f"{TS}/Resources/Trees/Tree.png",
                           (0, 0, 192, 192), escala=0.78)
        q.save(os.path.join(pasta, f"arvore_{i + 1}.png"))
    #Construções: cabana goblin (inteira e destruída) e casa
    c = folha("construcao bioma neve.webp")
    casa_goblin = f"{TS}/Factions/Goblins/Buildings/Wood_House/Goblin_House.png"
    q, esc = no_lugar_de(sem_fundo(c, (110, 40, 336, 330), tol=30), casa_goblin)
    q.save(os.path.join(pasta, "goblin_house.png"))
    no_lugar_de(sem_fundo(c, (110, 334, 316, 520), tol=30), f"{TS}/Factions/Goblins/Buildings/Wood_House/Goblin_House_Destroyed.png",
                escala=esc)[0].save(os.path.join(pasta, "goblin_house_destruida.png"))
    no_lugar_de(sem_fundo(c, (118, 526, 327, 803), tol=30), f"{TS}/Factions/Knights/Buildings/House/House_Yellow.png")[0] \
        .save(os.path.join(pasta, "casa.png"))
#endregion


#region FAZENDA
def fazenda():
    pasta = os.path.join(SAIDA, "fazenda"); os.makedirs(pasta, exist_ok=True)
    f = folha("terreno e deco Fazenda.webp")
    textura = lambda c: Image.fromarray(f[c[1]:c[3], c[0]:c[2]]).convert("RGBA").resize((64, 64), Image.LANCZOS)
    grama = textura((6, 6, 122, 122)); areia = textura((10, 268, 118, 376))
    ESCURO = (29, 28, 33)
    #O formato das bordas vem do Tilemap_Flat; o miolo, da textura da fazenda.
    #Por usar o Tiny Swords, este flat.png não vai para o repositório (.gitignore)
    base = np.asarray(Image.open(f"{TS}/Terrain/Ground/Tilemap_Flat.png").convert("RGBA")).astype(int)
    plano = np.zeros_like(base)
    for col0, tex, contorno in ((0, grama, (34, 62, 30)), (5, areia, (92, 64, 34))):
        t = np.asarray(tex).astype(int)
        for cy in range(4):
            for cx in range(col0, col0 + 4):
                b = base[cy * 64:(cy + 1) * 64, cx * 64:(cx + 1) * 64]
                o = plano[cy * 64:(cy + 1) * 64, cx * 64:(cx + 1) * 64]
                o[:, :, :3] = t[:, :, :3]
                o[:, :, 3] = b[:, :, 3]
                escuro = b[:, :, :3].sum(2) < 150
                o[escuro, :3] = contorno
    plano = Image.fromarray(plano.astype(np.uint8))
    for col, caixas in ((4, [(912, 200, 950, 238), (842, 201, 884, 242)]), (9, [(197, 777, 220, 795), (135, 777, 163, 799)])):
        x = col * 64 + 4
        for c in caixas:
            p = sem_fundo(f, c, tol=40, fundo_cor=ESCURO); p = redim(p, p.width * 0.6, p.height * 0.6)
            plano.alpha_composite(p, (x, 58 - p.height)); x += p.width + 2
    plano.save(os.path.join(pasta, "flat.png"))
    enfeites = {1: (790, 924, 810, 946), 2: (721, 918, 749, 946), 3: (721, 918, 749, 946), 4: (553, 817, 599, 850),
                5: (10, 788, 57, 821), 6: (264, 785, 321, 826), 7: (584, 914, 633, 950), 8: (514, 907, 574, 952),
                9: (198, 902, 248, 953), 10: (909, 138, 946, 179), 11: (656, 915, 691, 947)}
    for i, c in enfeites.items():
        no_lugar_de(sem_fundo(f, c, tol=40, fundo_cor=ESCURO), f"{TS}/Deco/{i:02d}.png")[0].save(os.path.join(pasta, f"deco_{i:02d}.png"))
    #Pinheiros do acampamento (arte do Wilson) no quadro da árvore do Tiny Swords
    for i, nome in enumerate(["pinheiro", "pinheiro_grande", "pinheiro_medio", "pinheiro"]):
        p = Image.open(f"Acampamento/sitio/{nome}.png").convert("RGBA")
        esc = min(1.25, 165 / p.height)
        no_lugar_de(p, f"{TS}/Resources/Trees/Tree.png", (0, 0, 192, 192), escala=esc)[0] \
            .save(os.path.join(pasta, f"arvore_{i + 1}.png"))
#endregion


#region COELHO
def coelho():
    """Folha do coelho: 8 quadros parado, 5 pulando e 1 dormindo, em quadros iguais."""
    f = folha("coelho.webp")
    linhas = [(273, [102, 263, 426, 590, 751, 917, 1077, 1244]), (528, [305, 484, 663, 849, 1032]), (731, [665])]
    LARGURA, ALTURA, ESC = 160, 162, 0.32
    quadros = []
    for base, centros in linhas:
        for cx in centros:
            p = sem_fundo(f, (cx - LARGURA // 2, base - ALTURA + 4, cx + LARGURA // 2, base + 4), tol=30, cortar=False)
            quadros.append(redim(p, LARGURA * ESC, ALTURA * ESC))
    w, h = quadros[0].size
    tira = Image.new("RGBA", (w * len(quadros), h))
    for i, q in enumerate(quadros): tira.alpha_composite(q, (i * w, 0))
    tira.save(os.path.join(SAIDA, "coelho.png"))
    print("coelho", len(quadros), "quadros de", w, "x", h)
#endregion


if __name__ == "__main__":
    neve(); fazenda(); coelho()
