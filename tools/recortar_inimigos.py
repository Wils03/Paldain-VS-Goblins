"""Refaz os inimigos dos biomas a partir das folhas do Wilson (tools/arte_inimigos/).

As folhas vieram num traço mais liso e maior que o do Tiny Swords, com quadros
virando de lado e sem caminhada. Este script:
  1. recorta cada quadro e tira o fundo e a sombra pintada;
  2. vira os quadros para o mesmo lado (direita) e alinha pelos pés;
  3. reduz para o tamanho dos goblins, passa para uma paleta curta e põe o
     contorno escuro e a sombra no chão do Tiny Swords;
  4. monta as animações: parado, caminhada (feita com as pernas recortadas
     do quadro de frente) e ataque.

Saída: Enimes/<inimigo>/<inimigo>.png, quadros de 192x192, uma fileira por
animação (Idle, Run, Attack), os pés em (96, 133) como nos goblins.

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
            q[f'{r}{c}'] = Image.fromarray(np.dstack([sub, m * 255]).astype('uint8'), 'RGBA')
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


def andar(im, quadril, perna_esq, perna_dir, erguer, balanco):
    """Caminhada de frente: ergue uma perna de cada vez e balança o corpo.
    quadril: y onde as pernas começam; pernas: (x0, x1) de cada uma."""
    w, h = im.size
    corpo = im.copy()
    ImageDraw.Draw(corpo).rectangle((perna_esq[0], quadril, perna_dir[1], h), fill=(0, 0, 0, 0))
    pe = im.crop((perna_esq[0], quadril, perna_esq[1], h))
    pd = im.crop((perna_dir[0], quadril, perna_dir[1], h))
    # (perna esq. erguida, perna dir. erguida, corpo sobe, corpo de lado)
    # o corpo nunca sobe acima do quadril (abriria um vão): ele desce no apoio
    b = balanco
    passos = [(0, 0, -b, 0), (erguer, 0, 0, -b), (erguer // 3, 0, -b // 2, 0),
              (0, 0, -b, 0), (0, erguer, 0, b), (0, erguer // 3, -b // 2, 0)]
    out = []
    for le, ld, sobe, lado in passos:
        q = Image.new('RGBA', (w, h + erguer), (0, 0, 0, 0))
        # a parte da perna que subiria para dentro do corpo fica escondida
        q.alpha_composite(pe.crop((0, le, pe.width, pe.height)), (perna_esq[0], quadril))
        q.alpha_composite(pd.crop((0, ld, pd.width, pd.height)), (perna_dir[0], quadril))
        tmp = Image.new('RGBA', q.size, (0, 0, 0, 0))
        tmp.alpha_composite(corpo, (lado, -sobe))
        q.alpha_composite(tmp)
        out.append(q.crop((0, 0, w, h)))
    return out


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
        for im in quadros:
            todos.append(no_quadro(im, ancora(im, faixa_topo), escala, saturacao))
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
def esqueleto():
    q = recortar('esqueleto_gelo.webp',
                 [(50, 244), (306, 501), (529, 674), (694, 840), (857, 1013)],
                 [(36, 242), (279, 506), (534, 745), (792, 1003)])
    # linha 0: parado de frente (01 e 03 vêm espelhados); linha 1: de costas;
    # linha 2: golpe para a esquerda; linhas 3-4: golpe para a direita
    parado = [q['00'], esp(q['01']), q['02'], esp(q['03'])]
    run = andar(q['00'], quadril=158, perna_esq=(60, 100), perna_dir=(100, 140), erguer=10, balanco=4)
    ataque = [q['30'], q['31'], q['40'], q['41'], q['41'], q['42']]
    montar('esqueleto_gelo', [('Idle', parado), ('Run', run), ('Attack', ataque)],
           escala=0.40, cores=18, sombra=(40, 10), faixa_topo=(0.0, 0.3))


def yeti():
    q = recortar('yeti.webp',
                 [(28, 240), (281, 496), (521, 760), (790, 1006)],
                 [(10, 245), (264, 502), (514, 765), (785, 1007)])
    # linha 0: parado; linha 1: punhos e rugido; linha 2: soco no chão;
    # linha 3: lado/costas misturados (não usada)
    parado = [q['00'], q['01'], q['03'], q['01']]
    run = andar(q['00'], quadril=172, perna_esq=(66, 124), perna_dir=(124, 186), erguer=12, balanco=5)
    ataque = [q['13'], q['10'], q['20'], q['21'], q['22'], q['22'], q['23']]
    montar('yeti', [('Idle', parado), ('Run', run), ('Attack', ataque)],
           escala=0.50, cores=18, sombra=(76, 16), faixa_topo=(0.35, 0.75))


if __name__ == '__main__':
    esqueleto()
    yeti()
