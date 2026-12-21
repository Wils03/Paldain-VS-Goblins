"""Refaz os inimigos dos biomas a partir das folhas do Wilson (tools/arte_inimigos/).

As folhas vieram num traço mais liso e maior que o do Tiny Swords, com quadros
virando de lado e sem caminhada. Este script:
  1. recorta cada quadro e tira o fundo e a sombra pintada;
  2. vira os quadros para o mesmo lado (direita) e alinha pelos pés;
  3. reduz para o tamanho dos goblins, passa para uma paleta curta e põe o
     contorno escuro e a sombra no chão do Tiny Swords;
  4. monta as animações: parado, caminhada (feita com as pernas recortadas
     de uma pose de lado) e ataque.

Saída: Enimes/<inimigo>/<inimigo>.png, quadros de 192x192, uma fileira por
animação (Idle, Run, Attack e, no yeti, Throw), os pés em (96, 133) como nos goblins.

Uso: python tools/recortar_inimigos.py   (precisa de Pillow e numpy)
"""
import os
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

RAIZ = os.path.normpath(os.path.join(os.path.dirname(__file__), '..'))
FOLHAS = os.path.join(RAIZ, 'tools', 'arte_inimigos')

CELULA = 192
PES = (96, 133)
CONTORNO = (22, 28, 46)
SOMBRA = (22, 28, 46, 80)
# margem em volta de cada quadro recortado; as coordenadas escritas abaixo
# (caixas, pivôs) são do quadro sem margem, e as funções somam M
M = 40


# ---------------------------------------------------------------- recorte
def inundar(livre):
    """Pixels de 'livre' ligados à borda do recorte."""
    f = np.zeros_like(livre)
    f[0, :] = livre[0, :]; f[-1, :] = livre[-1, :]
    f[:, 0] = livre[:, 0]; f[:, -1] = livre[:, -1]
    while True:
        g = f.copy()
        g[1:] |= f[:-1]; g[:-1] |= f[1:]; g[:, 1:] |= f[:, :-1]; g[:, :-1] |= f[:, 1:]
        g &= livre
        if (g == f).all():
            return f
        f = g


def bolsoes(cand, minimo):
    """Manchas de 'cand' com pelo menos 'minimo' pixels (fundo preso entre partes)."""
    h, w = cand.shape
    vis = np.zeros_like(cand); out = np.zeros_like(cand)
    for y0, x0 in zip(*np.nonzero(cand)):
        if vis[y0, x0]:
            continue
        q = deque([(y0, x0)]); vis[y0, x0] = True; comp = []
        while q:
            y, x = q.popleft(); comp.append((y, x))
            for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= yy < h and 0 <= xx < w and cand[yy, xx] and not vis[yy, xx]:
                    vis[yy, xx] = True; q.append((yy, xx))
        if len(comp) >= minimo:
            for y, x in comp:
                out[y, x] = True
    return out


def mascara(a, fundo_cor, tol=16):
    d = np.abs(a - fundo_cor).sum(2)
    fundo = inundar(d <= tol)
    # a sombra azulada pintada no chão (só na parte de baixo do quadro)
    sombra = ((np.abs(a - np.array([64, 90, 110])).sum(2) < 45)
              | (np.abs(a - np.array([48, 66, 84])).sum(2) < 35) | (d <= 40))
    baixo = np.zeros_like(sombra); baixo[int(a.shape[0] * 0.78):] = True
    fundo |= inundar(fundo | (sombra & baixo))
    fundo |= bolsoes((d <= tol) & ~fundo, 120)
    m = Image.fromarray((~fundo * 255).astype('uint8'))
    m = m.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
    return np.asarray(m) > 0


def recortar(arquivo, linhas, colunas):
    """Dicionário 'LC' (linha, coluna) -> quadro RGBA no tamanho original."""
    a = np.asarray(Image.open(os.path.join(FOLHAS, arquivo)).convert('RGB')).astype(int)
    fundo_cor = a[5, 5]
    q = {}
    for r, (y0, y1) in enumerate(linhas):
        for c, (x0, x1) in enumerate(colunas):
            sub = a[max(0, y0 - 6):min(1024, y1 + 6), max(0, x0 - 6):min(1024, x1 + 6)]
            m = mascara(sub, fundo_cor)
            im = Image.fromarray(np.dstack([sub, m * 255]).astype('uint8'), 'RGBA')
            com_margem = Image.new('RGBA', (im.width + 2 * M, im.height + 2 * M), (0, 0, 0, 0))
            com_margem.paste(im, (M, M))
            q[f'{r}{c}'] = com_margem
    return q


# ---------------------------------------------------------------- ajuste
def ancora(im, faixa_topo):
    """(x, y) no tamanho original: x = centro da cabeça/tronco, y = pés."""
    m = np.asarray(im)[:, :, 3] > 0
    ys, xs = np.nonzero(m)
    linhas = np.nonzero(m.sum(1) >= 4)[0]   # ignora pontinhos soltos
    topo, fundo = linhas.min(), linhas.max()
    a, b = faixa_topo
    sel = (ys >= topo + (fundo - topo) * a) & (ys <= topo + (fundo - topo) * b)
    return float(xs[sel].mean()), float(fundo)


def separar(im, caixa):
    """Tira a parte dentro da caixa (ou da soma de várias caixas): devolve
    (resto, peça), ambos do tamanho do quadro."""
    caixas = caixa if isinstance(caixa, list) else [caixa]
    peca = Image.new('RGBA', im.size, (0, 0, 0, 0))
    resto = im.copy()
    for cx in caixas:
        x0, y0, x1, y1 = (v + M for v in cx)
        peca.paste(im.crop((x0, y0, x1, y1)), (x0, y0))
        ImageDraw.Draw(resto).rectangle((x0, y0, x1 - 1, y1 - 1), fill=(0, 0, 0, 0))
    return resto, peca


def separar_poligono(im, pontos):
    """Como separar, mas pela área de um polígono (para peças inclinadas, como um braço)."""
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).polygon([(x + M, y + M) for x, y in pontos], fill=255)
    peca = Image.new('RGBA', im.size, (0, 0, 0, 0)); peca.paste(im, (0, 0), m)
    resto = im.copy(); resto.paste((0, 0, 0, 0), (0, 0) + im.size, m)
    return resto, peca


def tapar(corpo, pontos, desloc):
    """Fecha o buraco deixado por uma peça tirada: os pixels vazios dentro do
    polígono recebem o pelo do próprio corpo, copiado de 'desloc' pixels ao lado."""
    m = Image.new('L', corpo.size, 0)
    ImageDraw.Draw(m).polygon([(x + M, y + M) for x, y in pontos], fill=255)
    a = np.asarray(corpo).copy()
    fonte = np.roll(a, (desloc[1], desloc[0]), axis=(0, 1))
    buraco = (a[:, :, 3] == 0) & (np.asarray(m) > 0) & (fonte[:, :, 3] > 0)
    a[buraco] = fonte[buraco]
    return Image.fromarray(a, 'RGBA')


def mexer(peca, pivo, angulo=0.0, desloc=(0, 0)):
    """Gira a peça em volta do pivô (positivo = anti-horário: o pé vai para a frente)
    e depois a desloca."""
    return peca.rotate(angulo, resample=Image.NEAREST, center=(pivo[0] + M, pivo[1] + M),
                       translate=desloc)


def compor(*camadas):
    out = Image.new('RGBA', camadas[0].size, (0, 0, 0, 0))
    for c in camadas:
        out.alpha_composite(c)
    return out


def caminhar(im, perna_tras, perna_frente, abertura, erguer, braco=None, quadros=6, braco_tras=None):
    """Caminhada de lado, por peças: cada perna (caixa, pivô no quadril) balança
    em volta do quadril, a de trás e a da frente em oposição, e a que vai para a
    frente sobe um pouco (o pé sai do chão). 'abertura' é o ângulo entre as duas
    pernas no quadro original. O braço de trás (caixa, pivô no ombro, ângulo)
    balança junto. O corpo sobe e desce sozinho: o quadro é alinhado pelo pé
    que está no chão. 'braco_tras' (peça já recortada, pivô, ângulo) balança ao
    contrário do outro braço, por trás do corpo."""
    corpo, pt = separar(im, perna_tras[0])
    corpo, pf = separar(corpo, perna_frente[0])
    if braco:
        if isinstance(braco[0], Image.Image):
            pb = braco[0]                      # já recortado (e o corpo já tapado)
        else:
            corpo, pb = separar(corpo, braco[0])
    out = []
    for k in range(quadros):
        fase = 2 * np.pi * k / quadros
        meio = (1 - np.cos(fase)) / 2          # 0 = pose original, 1 = pernas trocadas
        rf, rt = -abertura * meio, abertura * meio
        sobe_f = erguer * max(0.0, -np.sin(fase))   # a da frente volta para a frente
        sobe_t = erguer * max(0.0, np.sin(fase))    # a de trás vai para a frente
        camadas = [mexer(pt, perna_tras[1], rt, (0, -round(sobe_t)))]
        if braco_tras:
            camadas.append(mexer(braco_tras[0], braco_tras[1], -braco_tras[2] * np.cos(fase)))
        # o braço vai para a frente quando a perna da frente vai para trás
        b = mexer(pb, braco[1], braco[2] * np.cos(fase)) if braco else None
        if b is not None and not braco[3]:
            camadas.append(b)
        camadas += [mexer(pf, perna_frente[1], rf, (0, -round(sobe_f))), corpo]
        if b is not None and braco[3]:
            camadas.append(b)
        out.append(compor(*camadas))
    return out


def respirar(im, quadril, desce=(0, 2, 3, 2)):
    """Parado: o tronco desce e sobe um pouco sobre as pernas."""
    corpo, pernas = separar(im, (-M, quadril, im.width, im.height))
    return [compor(pernas, mexer(corpo, (0, 0), 0, (0, d))) for d in desce]


def bola_de_neve(tamanho, centro, r):
    """Bola de neve na mão: branca, com o lado de baixo azulado."""
    im = Image.new('RGBA', tamanho, (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x, y = centro[0] + M, centro[1] + M
    d.ellipse((x - r, y - r, x + r, y + r), fill=(150, 200, 235))
    d.ellipse((x - r, y - r, x + r - 3, y + r - 4), fill=(240, 250, 255))
    d.ellipse((x - r + 3, y - r + 3, x - r + 7, y - r + 7), fill=(255, 255, 255))
    return im


def escurecer(im, fator=0.72):
    """Mesma peça mais escura e azulada: o braço do lado de lá do corpo."""
    a = np.asarray(im).astype(float).copy()
    a[:, :, 0] *= fator * 0.92; a[:, :, 1] *= fator * 0.97; a[:, :, 2] *= fator
    return Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')


def gelo(tamanho, pedras, cores=((205, 238, 252), (125, 185, 228), (72, 124, 176))):
    """Pedaços de gelo e neve voando: pedras = [(x, y, raio)] no quadro sem margem."""
    im = Image.new('RGBA', tamanho, (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i, (x, y, r) in enumerate(pedras):
        x += M; y += M
        pts = [(x - r, y), (x - r // 3, y - r), (x + r, y - r // 2), (x + r // 2, y + r // 2), (x - r // 2, y + r // 2)]
        d.polygon(pts, fill=cores[i % 3])
        d.polygon([(x - r // 3, y - r // 2), (x + r // 3, y - r // 2), (x, y)], fill=cores[0])
    return im


def inclinar(im, quadril, pivo, angulo, desloc):
    """Tronco (tudo acima do quadril) inclina em volta do pivô e avança/recua."""
    pernas, tronco = separar(im, (-M, -M, im.width, quadril))
    return compor(pernas, mexer(tronco, pivo, angulo, desloc))


def sem_pontinhos(im, minimo):
    """Tira manchas soltas pequenas (riscos de movimento)."""
    a = np.asarray(im).copy()
    manter = bolsoes(a[:, :, 3] > 0, minimo)
    a[~manter] = 0
    return Image.fromarray(a, 'RGBA')


def reduzir(im, escala):
    """Reduz sem franja: média com alfa pré-multiplicado, alfa cortado em 50%."""
    a = np.asarray(im).astype(float)
    pm = a.copy(); pm[:, :, :3] *= a[:, :, 3:4] / 255.0
    w, h = im.size
    nw, nh = max(1, round(w * escala)), max(1, round(h * escala))
    p = Image.fromarray(pm.clip(0, 255).astype('uint8'), 'RGBA').resize((nw, nh), Image.BOX)
    p = np.asarray(p).astype(float)
    al = p[:, :, 3:4]
    rgb = np.where(al > 0, p[:, :, :3] * 255.0 / np.maximum(al, 1), 0)
    alfa = np.where(p[:, :, 3] >= 128, 255, 0)
    return Image.fromarray(np.dstack([rgb, alfa]).clip(0, 255).astype('uint8'), 'RGBA')


def no_quadro(im, anc, escala, saturacao):
    p = reduzir(im, escala)
    # cores mais vivas, como as do Tiny Swords
    rgb = ImageEnhance.Color(p.convert('RGB')).enhance(saturacao)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.1)
    p = Image.merge('RGBA', (*rgb.split(), p.getchannel('A')))
    q = Image.new('RGBA', (CELULA, CELULA), (0, 0, 0, 0))
    q.alpha_composite(p, (round(PES[0] - anc[0] * escala), round(PES[1] - anc[1] * escala)))
    return q


def paleta(quadros, cores):
    """Paleta única para todos os quadros do inimigo (mediana das cores opacas)."""
    px = np.concatenate([np.asarray(q)[:, :, :3][np.asarray(q)[:, :, 3] > 0] for q in quadros])
    amostra = Image.fromarray(px.reshape(1, -1, 3).astype('uint8'), 'RGB')
    return amostra.quantize(colors=cores, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)


def estilizar(q, pal, largura_sombra):
    a = np.asarray(q)
    opaco = a[:, :, 3] > 0
    rgb = Image.fromarray(a[:, :, :3], 'RGB').quantize(palette=pal, dither=Image.Dither.NONE).convert('RGB')
    rgb = np.asarray(rgb).copy()
    # tons muito escuros viram o contorno do Tiny Swords
    luma = rgb @ np.array([0.299, 0.587, 0.114])
    rgb[(luma < 52) & opaco] = CONTORNO
    # contorno de 1 pixel por fora da silhueta
    borda = np.zeros_like(opaco)
    borda[1:] |= opaco[:-1]; borda[:-1] |= opaco[1:]; borda[:, 1:] |= opaco[:, :-1]; borda[:, :-1] |= opaco[:, 1:]
    borda &= ~opaco
    rgb[borda] = CONTORNO
    alfa = np.where(opaco | borda, 255, 0)
    corpo = Image.fromarray(np.dstack([rgb, alfa]).astype('uint8'), 'RGBA')
    # sombra no chão, embaixo de tudo
    out = Image.new('RGBA', (CELULA, CELULA), (0, 0, 0, 0))
    lw, lh = largura_sombra
    ImageDraw.Draw(out).ellipse((PES[0] - lw // 2, PES[1] - lh // 2 + 1, PES[0] + lw // 2, PES[1] + lh // 2 + 1), fill=SOMBRA)
    out.alpha_composite(corpo)
    return out


def montar(nome, animacoes, escala, cores, sombra, faixa_topo, saturacao=1.6):
    """animacoes: lista de (nome, [quadros RGBA originais]) já virados para a direita."""
    todos = []
    for _, quadros in animacoes:
        for item in quadros:
            # (quadro, x fixo): quadros feitos de uma mesma pose usam o x da pose,
            # senão a inclinação do tronco seria desfeita pelo alinhamento
            im, x = item if isinstance(item, tuple) else (item, None)
            ax, ay = ancora(im, faixa_topo)
            todos.append(no_quadro(im, (ax if x is None else x, ay), escala, saturacao))
    pal = paleta(todos, cores)
    larg = max(len(q) for _, q in animacoes)
    folha = Image.new('RGBA', (CELULA * larg, CELULA * len(animacoes)), (0, 0, 0, 0))
    i = 0
    for r, (_, quadros) in enumerate(animacoes):
        for c in range(len(quadros)):
            folha.alpha_composite(estilizar(todos[i], pal, sombra), (c * CELULA, r * CELULA))
            i += 1
    pasta = os.path.join(RAIZ, 'Enimes', nome)
    os.makedirs(pasta, exist_ok=True)
    folha.save(os.path.join(pasta, nome + '.png'))
    print(nome, [(n, len(q)) for n, q in animacoes])


def esp(im):
    return im.transpose(Image.FLIP_LEFT_RIGHT)


# ---------------------------------------------------------------- inimigos
# Na folha, os quadros de frente não andam e o golpe muda de lado a cada quadro.
# As animações são refeitas a partir de UMA pose de lado de cada um:
# pernas e braço recortados e girados em volta do quadril/ombro.
def recortar_magenta(arquivo, faixa_y, colunas, escala):
    """Quadros de uma folha com fundo magenta liso (a arte nova do Wilson), já
    na escala da arte antiga: lista de quadros RGBA com a margem M."""
    a = np.asarray(Image.open(os.path.join(FOLHAS, arquivo)).convert('RGB')).astype(int)
    quadros = []
    for x0, x1 in colunas:
        sub = a[faixa_y[0]:faixa_y[1], x0:x1]
        r, g, b = sub[..., 0], sub[..., 1], sub[..., 2]
        # magenta e a franja dele misturada com o contorno (nada do esqueleto é roxo)
        fundo = (r - g > 60) & (b - g > 60)
        rgb = np.where(fundo[..., None], 0, sub)
        # a arte veio com um tom rosado do fundo: tira o excesso de vermelho e
        # azul sobre o verde (osso fica cinza; gelo e pano, mais azuis que
        # vermelhos, não mudam)
        excesso = np.clip(np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1], 0, None)
        rgb = rgb.copy(); rgb[..., 0] -= excesso; rgb[..., 2] -= excesso
        im = Image.fromarray(np.dstack([rgb, np.where(fundo, 0, 255)]).astype('uint8'), 'RGBA')
        im = im.convert('RGBa').resize((round(im.width * escala), round(im.height * escala)), Image.LANCZOS).convert('RGBA')
        al = np.asarray(im).copy(); al[..., 3] = np.where(al[..., 3] >= 128, 255, 0)
        im = Image.fromarray(al, 'RGBA')
        com_margem = Image.new('RGBA', (im.width + 2 * M, im.height + 2 * M), (0, 0, 0, 0))
        com_margem.paste(im, (M, M))
        quadros.append(com_margem)
    return quadros


def altura(im):
    linhas = np.nonzero((np.asarray(im)[:, :, 3] > 0).sum(1) >= 4)[0]
    return linhas.max() - linhas.min()


def x_dos_pes(im):
    m = np.asarray(im)[:, :, 3] > 0
    linhas = np.nonzero(m.sum(1) >= 2)[0]
    ys, xs = np.nonzero(m[linhas.max() - 6:])
    return float(xs.mean())


# Arte nova do esqueleto (andando e atacando, 6 quadros cada, fundo magenta).
# A folha antiga só serve de medida, para o esqueleto continuar do mesmo tamanho.
FAIXA_ESQUELETO = (290, 480)
ANDANDO_ESQUELETO = [(38, 232), (252, 451), (475, 669), (696, 890), (910, 1109), (1130, 1325)]
ATACANDO_ESQUELETO = [(38, 232), (259, 443), (470, 662), (685, 901), (904, 1111), (1128, 1324)]
#Altura do quadril no recorte (sem margem, antes da escala): o parado respira acima dela
QUADRIL_ESQUELETO = 128


def esqueleto():
    antigo = recortar('esqueleto_gelo.webp',
                      [(50, 244), (306, 501), (529, 674), (694, 840), (857, 1013)],
                      [(36, 242), (279, 506), (534, 745), (792, 1003)])
    lado = sem_pontinhos(antigo['33'], 30)
    ataque = recortar_magenta('esqueleto_ataque.png', FAIXA_ESQUELETO, ATACANDO_ESQUELETO, 1.0)
    escala = altura(lado) / altura(ataque[0])
    ataque = recortar_magenta('esqueleto_ataque.png', FAIXA_ESQUELETO, ATACANDO_ESQUELETO, escala)
    andando = recortar_magenta('esqueleto_andando.png', FAIXA_ESQUELETO, ANDANDO_ESQUELETO, escala)

    # parado: a pose pronta do ataque, respirando
    x_pronto = ancora(ataque[0], (0.0, 0.3))[0]
    parado = [(f, x_pronto) for f in respirar(ataque[0], round(QUADRIL_ESQUELETO * escala))]
    # andando: cada quadro centrado pelo crânio
    run = andando
    # ataque: os pés ficam no lugar e o corpo vai junto com a lança
    recuo = x_pronto - x_dos_pes(ataque[0])
    golpe = [(f, x_dos_pes(f) + recuo) for f in ataque]
    montar('esqueleto_gelo', [('Idle', parado), ('Run', run), ('Attack', golpe)],
           escala=0.40, cores=18, sombra=(40, 10), faixa_topo=(0.0, 0.3))


# braço da frente do yeti (do ombro ao punho), o pelo da barriga que ele cobre
# e o cotovelo onde ele gira
BRACO_YETI = [(138, 116), (160, 110), (196, 131), (210, 150), (216, 178), (210, 192),
              (178, 192), (176, 168), (172, 164), (150, 161), (130, 142)]
BARRIGA_YETI = [(132, 112), (158, 110), (168, 135), (175, 166), (150, 162), (128, 144)]
COTOVELO_YETI = (145, 125)
# braço de trás (o punho escuro atrás do corpo), as costas que ele cobre e o ombro
BRACO_TRAS_YETI = [(70, 66), (94, 60), (95, 100), (93, 140), (88, 174), (40, 178), (40, 140), (55, 95)]
COSTAS_YETI = [(92, 58), (82, 76), (77, 104), (79, 138), (88, 172), (100, 172), (100, 58)]
OMBRO_YETI = (86, 72)


def yeti():
    q = recortar('yeti.webp',
                 [(28, 240), (281, 496), (521, 760), (790, 1006)],
                 [(10, 245), (264, 502), (514, 765), (785, 1007)])
    lado = q['32']                       # de lado, virado para a direita
    x_lado = ancora(lado, (0.35, 0.75))[0]
    corpo, braco = separar_poligono(lado, BRACO_YETI)
    corpo = tapar(corpo, BARRIGA_YETI, (40, 0))
    corpo, braco_tras = separar_poligono(corpo, BRACO_TRAS_YETI)
    corpo = tapar(corpo, COSTAS_YETI, (-24, 0))
    parado = [(f, x_lado) for f in respirar(lado, 150)]
    run = [(f, x_lado) for f in caminhar(
        corpo,
        perna_tras=((60, 172, 122, 230), (98, 172)),
        perna_frente=((128, 170, 196, 232), (155, 170)),   # até a ponta do pé
        abertura=28, erguer=8, braco=(braco, COTOVELO_YETI, 14, True),
        braco_tras=(braco_tras, OMBRO_YETI, 16))]

    # pancada no chão, de lado: o tronco recua e o punho sobe, o tronco cai
    # para a frente e o punho bate no chão à frente, levantando gelo
    # o tronco gira no quadril; as pernas guardam uma faixa a mais da cintura,
    # que fica por baixo e fecha a fresta quando o tronco inclina
    quadril, giro = 178, (112, 168)

    longe = escurecer(braco)

    def pose(tronco, cotovelo, pedras=(), avanco=0, passo=0, mao=None, ombro=0, dois=False):
        """avanco: o corpo vai para a frente; passo: a perna da frente avança
        (e a de trás estica) para a pancada cair longe dos pés; ombro: giro do
        braço de trás (positivo = para a frente e para cima); dois: os dois
        punhos juntos (o de lá é o da frente, mais escuro, um pouco recuado;
        uma tupla dá o deslocamento dele)."""
        _, cima = separar(corpo, (-M, -M, corpo.width, quadril))
        # (sem o punho de trás, que desce até a cintura e vai junto com o tronco)
        # (dando o passo, o traseiro sobe com o tronco: a faixa começa mais à frente)
        x0 = 104 if passo else 84
        _, pernas = separar(corpo, [(x0, 150, corpo.width, corpo.height), (-M, 176, corpo.width, corpo.height)])
        pernas, frente = separar(pernas, (128, 170, 196, 232))
        pernas, tras = separar(pernas, (60, 172, 128, 232))
        b = mexer(braco if mao is None else mao, COTOVELO_YETI, cotovelo)
        if dois:
            desloc = dois if isinstance(dois, tuple) else (-12, -6)
            outro = mexer(longe, COTOVELO_YETI, cotovelo + 6, desloc)
            cima = compor(outro, cima, b)
        else:
            cima = compor(mexer(braco_tras, OMBRO_YETI, ombro), cima, b)
        f = compor(mexer(tras, (98, 172), -passo * 0.6, (avanco // 3, 0)),
                   mexer(pernas, (0, 0), 0, (avanco // 2, 0)),
                   mexer(frente, (155, 170), passo, (avanco, 0)),
                   mexer(cima, giro, tronco, (avanco, 0)))
        if pedras:
            f = compor(f, gelo(f.size, [(x + avanco, y, r) for x, y, r in pedras]))
        return (f, x_lado)

    # os dois punhos sobem juntos e descem juntos
    ataque = [pose(0, 0),
              pose(8, 25, dois=True),
              pose(12, 45, dois=True),
              pose(-10, 15, avanco=8, passo=8, dois=True),
              pose(-28, 0, [(204, 212, 12), (178, 214, 9), (226, 220, 9), (192, 198, 8)], avanco=24, passo=18, dois=(10, -10)),
              pose(-28, 0, [(212, 190, 10), (172, 186, 8), (236, 204, 8), (196, 176, 7), (246, 220, 6)], avanco=24, passo=18, dois=(10, -10)),
              pose(-10, 0, [(226, 182, 6), (180, 170, 5), (250, 214, 5)], avanco=10, passo=8, dois=(0, -8))]
    # arremesso da bola de neve: pega a bola, recua com o braço para trás e
    # joga para a frente (a bola sai da mão no quadro 3)
    com_bola = compor(braco, bola_de_neve(braco.size, (204, 168), 11))
    # (o braço de trás vai para trás no impulso e para a frente ao soltar)
    arremesso = [pose(0, 0, mao=com_bola),
                 pose(8, 30, mao=com_bola, ombro=-15),
                 pose(13, 55, mao=com_bola, ombro=-25),
                 pose(-8, 20, avanco=6, passo=6, ombro=15),
                 pose(-12, -5, avanco=8, passo=8, ombro=28),
                 pose(-4, 0, avanco=3, passo=3, ombro=6)]
    montar('yeti', [('Idle', parado), ('Run', run), ('Attack', ataque), ('Throw', arremesso)],
           escala=0.50, cores=18, sombra=(76, 16), faixa_topo=(0.35, 0.75))


if __name__ == '__main__':
    import sys
    if 'esqueleto' in sys.argv or len(sys.argv) == 1: esqueleto()
    if 'yeti' in sys.argv or len(sys.argv) == 1: yeti()
