# Balanceamento: força do player x dificuldade

Retrato dos números do jogo hoje (dezembro de 2026) e propostas para a forja e
para a progressão. Os valores vêm do código; onde diz "medir", ainda falta jogar
e anotar.

## 1. Como a dificuldade cresce

Cada fase deixa os inimigos mais fortes (`systems/phase_manager.gd`, Inspector do
PhaseManager):

| Fase | Vida dos inimigos | Dano dos inimigos | Observação |
|-----:|------------------:|------------------:|------------|
| 1 | 1,0x | 1,0x | |
| 3 | 1,4x | 1,6x | invasor pode aparecer desde a fase 2 (35% de chance) |
| 5 | 1,8x | 2,2x | chefe sorteado (Rei goblin ou Xamã goblin) |
| 8 | 2,4x | 3,1x | |
| 10 | 2,8x | 3,7x | chefe sorteado |
| 15 | 3,8x | 5,2x | chefe sorteado |
| 20 | 4,8x | 6,7x | |

- Vida: +20% por fase. Dano: +30% por fase. As duas curvas são retas: não param de subir.
- Fase normal: 3 min. Fase de chefe: 5 min; no fim do tempo o chefe entra em fúria (+50% de dano, mais rápido).
- Durante o chefe, os goblins comuns ficam em 40% do limite.

Base dos inimigos: goblin com tocha 20 de vida, goblin TNT 30, invasor 300, Rei
goblin 800, Xamã goblin 650.

## 2. Como o player fica mais forte

### Loja (entre fases, só vale na expedição)

| Melhoria | Por nível | Máximo | Preço dos níveis | Total para o máximo |
|----------|----------:|-------:|------------------|--------------------:|
| Vida máxima | +5% | 10 (+50%) | 5, 7, 9 ... 23 | 140 de ouro |
| Dano de ataque | +5% | 10 (+50%) | 5, 7, 9 ... 23 | 140 |
| Dano do especial | +5% (e -2 s de recarga a cada 2 níveis, mínimo 10 s) | 10 | 5, 7, 9 ... 23 | 140 |
| Velocidade | +5% | 10 (+50%) | 5, 7, 9 ... 23 | 140 |

Tudo no máximo: 560 de ouro. Ouro por fase: **medir**.

### Equipamentos (baú e chefes, só valem na expedição)

| Item | Efeito |
|------|--------|
| Espada/arco/adaga flamejante | +25% de dano e queima |
| Anel de rubi | +1 de vida por abate |
| Anel de esmeralda | +25% de ouro |
| Amuleto sagrado | -20% na recarga do especial |
| Botas do vento | +10% de velocidade |
| Escudo do guardião | -15% de dano recebido |

### Comida (acampamento, vale a expedição inteira, um prato por vez)

| Prato | Efeito |
|-------|--------|
| Pão de milho | vida máxima +20 |
| Sopa de cenoura | velocidade +12% |
| Ensopado de nabo | dano +15% |
| Torta da colheita | recupera 1 de vida a cada 3 s |

### Personagens

| | Vida | Dano | Velocidade | Passiva |
|-|-----:|-----:|-----------:|---------|
| Paladino | 100 | 15 | 1,0x | recebe 15% menos dano |
| Arqueiro | 70 | 10,5 | 1,08x | +10% de dano nas flechas |
| Artificer | 85 | 9,75 | 1,04x | desconto na loja |

## 3. A conta que importa

Melhor caso do paladino lá pela fase 8, com tudo comprado e os itens certos:

- **Dano:** 1,5 (loja) x 1,25 (espada) x 1,15 (ensopado) = **~2,2x**. Os inimigos têm 2,4x de vida: o player mata um pouco mais devagar que na fase 1.
- **Vida e defesa:** 1,5 (loja) x proteção 15% + 15% (escudo) = equivale a **~2,1x** de resistência. Os inimigos batem 3,1x: cada golpe tira cerca de 50% a mais, proporcionalmente, do que na fase 1.

Conclusão: o player acompanha a vida dos inimigos até a fase 8, mais ou menos,
mas o dano dos inimigos passa na frente já na fase 5 ou 6. Depois da 10, só
habilidade segura.

### Onde as regras novas apertam

1. **Retomar de onde parou:** volta ao acampamento, e a loja e os itens zeram.
   Recomeçar na fase 6 com o personagem básico é enfrentar 2,5x de dano com 1,0x
   de força. **Esse é o ponto mais perigoso hoje.**
2. **3 vidas:** morrer recua só uma fase, ainda com o personagem zerado. Pode
   virar um ciclo de morrer na mesma fase até gastar as vidas.
3. **Chefe sorteado:** o Xamã cobra correr atrás dele; o Rei cobra fugir dos
   círculos. Bom para variar, mas o mesmo número de fase serve para os dois.

## 4. Propostas

### A. Forja: a progressão que fica entre expedições

Os seus assets da forja entram aqui. A forja melhora a arma e a armadura de
forma **permanente** (fica salva, como a horta).

| Nível | Arma (dano) | Armadura (defesa) | Custo sugerido |
|------:|------------:|------------------:|----------------|
| 1 | +8% | -5% de dano recebido | 3 minérios |
| 2 | +16% | -10% | 6 minérios + 1 núcleo de chefe |
| 3 | +25% | -15% | 10 minérios + 2 núcleos |
| 4 | +35% | -20% | 15 minérios + 3 núcleos |
| 5 | +45% | -25% | 20 minérios + 4 núcleos |

- **Minério:** cai dos goblins TNT (como as sementes) e de pedras quebráveis no mapa.
- **Núcleo de chefe:** cada chefe derrotado dá 1. Os níveis altos ficam presos a vencer chefes.
- Morrendo, vale a mesma regra das sementes: perde o que achou naquela fase.

Com a forja no nível 3, o paladino da fase 8 passa de ~2,2x para ~2,7x de dano e
de ~2,1x para ~2,6x de resistência: fica no páreo até a fase 10.

### B. Suavizar a curva dos inimigos

Trocar a reta por uma curva que desacelera:

| Fase | Dano hoje (+30%/fase) | Proposta (+20% até a 5, +12% depois) |
|-----:|----------------------:|-------------------------------------:|
| 5 | 2,2x | 1,8x |
| 10 | 3,7x | 2,4x |
| 15 | 5,2x | 3,0x |
| 20 | 6,7x | 3,6x |

A vida pode seguir igual (+20%), porque a forja e a loja acompanham.

### C. Ajustes nas regras novas

- **Retomar com reforço:** ao recomeçar numa fase N, ganha ouro inicial (ex.: 15 x (N - 1)) para comprar logo na primeira loja. Assim a fase 6 não começa com o personagem básico.
- **Morte com sobra:** a cada morte, o ouro guardado no acampamento (se existir) não se perde; só o da fase.
- **Chefe por fase:** o chefe sorteado escala com a fase (Rei da fase 10 > Rei da fase 5), como já acontece. Opcional: chefes novos só entram no sorteio depois da fase 10.

### D. Upgrades mais complexos (para depois da forja)

- **Ramificação na loja:** no nível 5 de cada melhoria, escolher um de dois bônus (ex.: dano → "crítico 10%" ou "atravessa 1 inimigo").
- **Sinergias de itens:** espada flamejante + anel de rubi = abate em chamas cura em dobro.
- **Níveis do personagem:** XP por abate e uma passiva escolhida a cada nível, fora da loja.

## 5. O que medir jogando

- Ouro médio por fase (fases 1, 5 e 10).
- Tempo para matar o Rei e o Xamã nas fases 5 e 10.
- Vida perdida por fase com e sem as melhorias.
- Em que fase cada personagem morre sem loja (para calibrar o "retomar").
