# Ideias para implementação — Expedição às Terras Selvagens

Documento vivo: ideias ainda em discussão. Marque `[x]` quando algo for implementado.

---

## 1. Fases com tempo limitado

O jogo deixa de ser uma sobrevivência infinita e vira uma sequência de fases cronometradas, intercaladas com a loja.

| Fase | Duração | Observação |
|---|---|---|
| 1 | 3:00 | Introdução: só o mob spawner + casas lentas |
| 2 | 4:30 | |
| 3 | 6:00 | |
| 4+ | +1:30 por fase (ou fixo em 6:00) | A definir |

**Fluxo:**
```
Fase N (tempo corre) ──tempo acabou──► Fim da fase
   │                                       │
   └─ player morre ─► Game Over            ▼
                                  Player volta ao ponto de spawn
                                  Inimigos somem / param
                                           │
                                           ▼
                                  LOJA (30 s a 1 min)
                                  [botão "Próxima fase"]
                                           │
                                           ▼
                                      Fase N + 1
```

**Ao terminar a fase:**
- [ ] Parar todos os spawners (mob spawner e casas).
- [ ] Remover os inimigos vivos (talvez com uma animação de fuga/fumaça) ou deixá-los congelados.
- [ ] Levar o player de volta ao ponto onde ele nasceu (guardar a posição inicial no `_ready` do player).
- [ ] Mostrar "Fase concluída!" com o resumo: tempo, abates, ouro ganho na fase.

**Ideias em aberto:**
- A loja abre automaticamente ou o player precisa andar até ela (ex.: a casa dos cavaleiros perto do spawn vira a loja)?
- O ritual recarrega entre fases?
- A vida é restaurada entre fases (total, parcial, ou só comprando)?

---

## 2. Loja (entre as fases)

- **Tempo:** de 30 s a 1 min, com um contador na tela. Ao zerar, a próxima fase começa sozinha.
- **Botão "Próxima fase":** para quem já terminou as compras.
- **Moeda:** o ouro (`GameManager.gold_counter`), que já cai dos inimigos.
- **Pausa:** durante a loja não há inimigos; o tempo da loja não conta para o tempo da fase.

### Upgrades do player (rascunho)

| Atributo | O que muda no código | Valor base atual | Por nível (sugestão) |
|---|---|---|---|
| **Ataque** | `attack_player` (dano da espada) | 15 (no `main.tscn`) | +20% |
| **Vida** | `max_health` (e cura o valor ganho) | 100 | +20 |
| **Agilidade** | `speed` (movimento) e talvez o tempo do ataque (`attack_cooldown`) | 3 | +8% |
| **Resistência** | novo: reduz o dano recebido em `damage()` | 0% | +5% (teto de 50%) |
| **Ritual** (extra) | `ritual_damage` / `ritual_interval` | 20 / 30 s | +dano ou −2 s |

**Preço:** cresce a cada nível comprado, por exemplo `preço = base × 1,5^nível` (10, 15, 22, 33, 50…).

**Itens consumíveis (ideia):** poção de vida cheia, escudo temporário, "isca" que atrai goblins.

---

## 3. Dificuldade por fase e por evolução do player

> **Feito:** a cada fase os inimigos ganham +20% de vida e +30% de dano sobre a fase 1 (`vida_por_fase` e `dano_por_fase`, no Inspector do `PhaseManager`). O restante da lista ainda é ideia.

A dificuldade deve subir com **o tempo de jogo** e com **a força do player**, para os upgrades não deixarem o jogo fácil demais.

- **Por fase:** cada fase aumenta
  - o limite do mob spawner (`limite_inicial` / `limite_maximo`, já existem),
  - a frequência das casas (`spawn_interval`),
  - a vida e o dano dos inimigos (multiplicador aplicado no spawn),
  - a proporção de goblins TNT.
- **Por evolução:** um "poder do player" (soma dos níveis comprados) aumenta levemente a vida dos inimigos, por exemplo +5% por nível total.
- **Dentro da fase:** o `DificultySystem` continua controlando as ondas, reiniciando o tempo a cada fase.

---

## 4. Casas dos goblins destrutíveis + mob reparador

As casas (spawners fixos) passam a ser alvos: o player pode destruí-las para frear o spawn, e os goblins tentam consertá-las. Isso cria uma decisão constante: lutar contra a horda ou ir atrás das casas.

> **Implementado (versão 1):** vida 100 com barra (vermelha = vida, amarela = conserto), dano da espada e do ritual, sprite destruído, 3 moedas de recompensa, reparador (Pawn roxo com marreta) enviado pelas casas inteiras a cada 10 s enquanto houver mais casas destruídas do que reparadores, conserto de 8 de vida/s, dano durante o conserto desfaz o progresso, e reconstrução automática após 90 s como reserva (caso todas as casas caiam). Tudo ajustável no Inspector da casa (`systems/house_spawner.gd`) e do reparador (`Enimes/repairer.tscn`, nó "Repair House").

### Vida da casa
- [ ] Barra de vida em cima de cada casa (mesmo estilo da barra do player).
- [ ] A espada e o ritual causam dano na casa (a casa entra num grupo próprio, ex. `"spawners"`, e o `deal_damage_to_enemies()` / ritual passam a considerá-lo).
- [ ] Feedback de dano: piscar vermelho (igual aos inimigos) e o dígito de dano (`damage_digit.tscn`).
- [ ] Vida sugerida: 150 (≈ 10 golpes com o ataque base).

### Casa destruída
- [ ] Ao zerar a vida, troca o sprite por `Goblin_House_Destroyed.png` (já existe no Tiny Swords) e para de soltar goblins.
- [ ] Efeitos: explosão/fumaça (`Effects/Explosion`, `Effects/Fire`) e talvez um drop de ouro maior como recompensa.
- [ ] A colisão continua (os escombros ainda bloqueiam), ou fica menor — a decidir.

### Como ela volta a funcionar (duas opções, podem coexistir)
1. **Por tempo:** depois de X segundos (ex.: 45 s) a casa se reconstrói sozinha com a vida cheia.
2. **Por conserto (preferida):** um **mob reparador** vai até a casa e a conserta.
   - Enquanto conserta, a vida da casa sobe aos poucos (ex.: +10/s); uma barra mostra o progresso.
   - Se o player matar o reparador, o conserto para (e a vida reconstruída até ali fica, ou se perde — a decidir).
   - Ao chegar à vida cheia, a casa volta a soltar goblins.

### Mob reparador
- **Comportamento:** em vez de seguir o player, procura a casa destruída mais próxima, anda até ela e fica "martelando". Se não houver casa destruída, fica perto da vila (ou foge do player).
- **Origem:** sai de uma casa ainda inteira, ou de um ponto fixo da vila (ex.: uma torre/acampamento), a cada X segundos enquanto existir alguma casa destruída.
- **Fraco em combate:** pouca vida e quase nenhum dano; o perigo é deixá-lo trabalhar.
- **Sprite (preferido): Pawn com marreta**, já no projeto em `Addons/Tiny Swords/Factions/Knights/Troops/Pawn/<Cor>/Pawn_<Cor>.png` (é a mesma folha usada pelo inimigo `Enimes/pawn.tscn`). Folha 1152×1152, quadros de 192 px, 6 por linha:
  - linha 0 — parado
  - linha 1 — andando
  - **linha 2 — golpe de marreta** (para o conserto)
  - linha 3 — golpe de machado
  - linhas 4 e 5 — carregando recurso (parado / andando)
  - Cores disponíveis: Red, Blue, Purple, Yellow. Para diferenciar do Pawn inimigo comum, usar outra cor (ex.: Purple) ou um `modulate`.
- **Alternativa:** o *Tiny Swords (Free Pack)* (em `GODOT/Assets`, fora do projeto) tem um Pawn com martelo pequeno em 5 cores (inclusive **preto**), com arquivos separados: `Pawn_Run Hammer.png` (6 quadros), `Pawn_Idle Hammer.png` (8) e `Pawn_Interact Hammer.png` (3).
- **Sprites de construção (opcional):** o Update 010 tem `Wood_Tower_InConstruction.png` (torre goblin em obra) e `House_Construction.png` (casa dos cavaleiros); a casa goblin não tem versão "em obra", então durante o conserto dá para usar a casa destruída com a barra de progresso, ou alternar entre destruída e inteira.
- **Código:** cabe no padrão de componentes já usado nos inimigos: um novo comportamento `comportamentos/repair_house.gd` no lugar do `Follow Player`, e a tag `origem = "reparador"`.

### Pontos de balanceamento
- Quantos reparadores podem existir ao mesmo tempo (1 por casa destruída?).
- Se destruir todas as casas dá algum bônus (ex.: fim antecipado da fase, ouro extra).
- Com as fases (seção 1), as casas podem começar a fase seguinte reconstruídas.

---

## 5. Ideias para depois (não implementar ainda)

### Mina de ouro
Sprites em `Addons/Tiny Swords/Resources/Gold Mine/` (192×128): `GoldMine_Active.png`, `GoldMine_Inactive.png`, `GoldMine_Destroyed.png`.
- **Fonte de ouro do player:** ficar perto da mina (ou interagir) gera ouro com o tempo, enquanto a horda pressiona. Um ponto de risco/recompensa no mapa.
- **Ou objetivo dos goblins:** goblins tentam tomar/destruir a mina; se ela for destruída, o player perde a renda até consertá-la (espelho das casas dos goblins).
- **Estados:** ativa (gerando), inativa (esgotada/esperando), destruída.
- Combina com a loja entre fases (seção 2): mais ouro = mais upgrades.

### Goblin do barril explosivo (kamikaze)
Sprite em `Addons/Tiny Swords/Factions/Goblins/Troops/Barrel/<Cor>/Barrel_<Cor>.png` (768×768, quadros de 128 px):
- linha 0 — barril fechado, parado (disfarçado)
- linhas 1 a 3 — o goblin espia/sai do barril e volta a se esconder
- linha 4 — andando com o barril
- linha 5 — pavio aceso, prestes a explodir
- **Comportamento:** fica disfarçado de barril comum pelo mapa; quando o player chega perto, acorda, corre até ele, acende o pavio e explode (dano em área, como a dinamite do goblin TNT). Matar antes que chegue evita a explosão.
- **Variações:** a explosão também fere outros goblins (dá para usar a favor do player); barris "falsos" decorativos misturados aos reais.

### Companions (aliados que seguem o player)
Sprites em `Addons/Tiny Swords/Factions/Knights/Troops/`: `Pawn`, `Archer`, `Warrior`.
- **Ideia:** aliados que seguem o paladino e ajudam na batalha.
  - **Peão aliado:** coleta ouro/carne do chão e traz para o player; pode consertar coisas (espelho do goblin reparador).
  - **Arqueiro:** fica um pouco atrás do player e atira flechas no goblin mais próximo.
  - **Guerreiro:** fica perto do player e ataca corpo a corpo, segurando o cerco.
- **Como conseguir:** comprar na loja entre as fases (ex.: contratar 1 aliado por vez, com limite), ou resgatar aliados presos no mapa.
- **Comportamento base:** seguir o player mantendo distância (formação simples em volta dele), escolher alvo, ter vida própria e poder morrer; os goblins também passam a mirar neles.
- **Upgrades possíveis:** vida/dano dos aliados, quantidade máxima, reviver na loja.

### Novos inimigos e inimigos de elite
- **Novos tipos:** o goblin do barril (acima) e outros que fujam do "andar até o player e bater" (ex.: atirador à distância, goblin que rouba ouro do chão e foge).
- **Elite:** versão mais forte de um inimigo comum — mais vida, mais dano, um pouco maior, com cor/brilho diferente — e com loot melhor (mais ouro, chance maior de poção/carne dourada). Aparece com mais frequência nas fases avançadas.

### Chefes (bosses)
- **Regra:** a cada X fases concluídas aparece um chefe para tentar acabar com o player.
- **Já existe a base:** o `PhaseManager` tem `fases_boss` (lista das fases de chefe) e `duracao_fase_boss` (até 5 min), e o HUD já mostra "Fase N - BOSS". Falta o chefe em si.
- **Ideias de chefe:** goblin gigante com barra de vida no topo da tela, ataques com padrão (investida, chuva de dinamite, chamar reforços), fases do chefe conforme a vida cai.
- **Recompensa:** muito ouro e/ou um upgrade especial ao derrotar.

### Auto-ataque
- **Ideia:** o paladino ataca sozinho quando há um inimigo no alcance da espada, sem precisar clicar.
- **Mira:** no inimigo mais próximo, usando as 8 direções de ataque que já existem (`direcao_de_mira()` em `player.gd`).
- **Como ligar:** opção no menu (desligada no PC, talvez ligada no celular, onde ajuda mais) ou um upgrade da loja.
- **Cuidados:** atacar deixa o player mais lento, então o automático não pode atrapalhar a fuga; decidir também se ele ataca as casas dos goblins.

### Usar os efeitos de explosão e fogo
Sprites em `Addons/Tiny Swords/Effects/Explosion/Explosions.png` (já usado na dinamite do goblin TNT) e `Addons/Tiny Swords/Effects/Fire/Fire.png` (ainda sem uso).
- **Casa do goblin pegando fogo:** quando a vida da casa fica baixa, fogo em cima dela; ao ser destruída, explosão + fogo que vai apagando.
- **Chão em chamas:** a dinamite deixa uma área com fogo por alguns segundos que dá dano a quem passar (player e goblins).
- **Goblin da tocha:** o ataque pode acender fogo no chão às vezes (inimigo de elite).
- **Barril explosivo:** a explosão do goblin kamikaze (acima).
- **Ritual/upgrade de fogo:** um upgrade da loja que faz o ritual do paladino deixar fogo no chão ou explodir inimigos que morrem nele.
- **Ataque de chefe:** chuva de explosões marcadas no chão antes de cair.

---

## 6. Como organizar no código (proposta)

- **`PhaseManager`** (novo nó no `main.tscn` ou autoload): controla o estado `FASE` → `FIM_DA_FASE` → `LOJA` → `FASE`, o cronômetro, a duração de cada fase e liga/desliga os spawners.
- **`PlayerStats`** (novo `Resource` guardado no `GameManager`): níveis de cada upgrade. Precisa sobreviver entre fases; no Game Over volta ao zero.
- **`ShopUI`** (nova cena em `UI/`): botões de upgrade com preço, contador de tempo e o botão "Próxima fase". Pode reaproveitar os banners e botões do Tiny Swords que já estão no projeto (`UI/Buttons`, `UI/Banners`).
- **Player:** ao entrar na fase, aplica os `PlayerStats` sobre os valores base (`attack_player`, `max_health`, `speed`, resistência).
- **Spawners:** recebem da fase o multiplicador de dificuldade (vida/dano dos inimigos, limite, intervalo).
- **GameManager:** hoje o `time_elapsed` é o tempo total; vai precisar também de um tempo **da fase**, e o `reset()` deve zerar os `PlayerStats`.

---

## 7. Regras de spawn já implementadas (referência)

- **Mob spawner em volta do player — progressão por tempo (fases com cotas):** matar um libera a vaga, então o spawn é contínuo. Editável no Inspector do `MobSpawner` (lista **Fases**, recurso `systems/spawn_fase.gd`).

  | Fase | Máximo | Ovelhas | Pawns | Goblins com tocha | Goblins TNT |
  |---|---|---|---|---|---|
  | 0:00 – 1:00 | 10 | 6 | 4 | — | — |
  | 1:00 – 3:00 | 10 | 3 | 3 | 4 | — |
  | 3:00 em diante | 12 | 2 | 3 | 5 | 2 |

- **Casas dos goblins — liberação por tempo:** quietas até 1:00; goblin com tocha a partir de 1:00 e TNT a partir de 3:00 (pesos 2:1).
- **Limite compartilhado:** o máximo e as cotas de cada fase valem para **todos os inimigos no mapa** (spawner + casas). Uma casa só solta um tipo se ainda houver vaga na cota da fase. Reparadores não contam no limite.
- **Divisão da cota de cada goblin** (Inspector do `MobSpawner`, "Divisão da cota"): `porcentagem_ao_redor` = parte reservada para nascer perto do player (padrão 50%, arredonda para cima); `porcentagem_casas` = máximo que as casas podem ocupar (padrão 50%, arredonda para baixo). Com 50/50: fase 1:00–3:00 → casas até 2 tochas; fase 3:00+ → casas até 2 tochas e 1 TNT.
- **Casas dos goblins:** spawners fixos, soltam um goblin (tocha ou TNT) a cada 8 s pela porta, sem limite. (`systems/house_spawner.gd`.)
- **Tag de origem:** todo inimigo sabe quem o criou (`origem = "mob_spawner"` ou `"casa"`) e entra no grupo `origem_<nome>`.
- **Cerco:** os inimigos param ao encostar no player e o player não atravessa a horda; se ele se descuidar, fica preso.
- **Spawn seguro:** nunca na água nem dentro de paredes, árvores ou casas (`systems/spawn_utils.gd`).

> Com as fases de jogo (seção 1), as fases do spawner podem passar a contar o tempo **da fase** em vez do tempo total.

---

## 8. Ajustes pendentes notados no código original

Pequenos bugs encontrados durante a recuperação do projeto; vale corrigir antes de balancear as fases:

- [x] **Inimigo só morria no golpe seguinte** ao que zerava a vida. Corrigido: agora morre no próprio golpe.
- [ ] **Ondas do DificultySystem:** a fórmula `sin(wave_duration / ((time/60) * TAU))` divide pelo tempo, então a onda fica caótica no começo e quase parada depois. O esperado é `sin((time * TAU) / wave_duration)`.
- [ ] **Sorteio de loot:** em `loot.gd`, `max_chance =+ drop_chance` (deveria ser `+=`) faz o sorteio usar só a última chance da lista.
- [x] **Dano aleatório podia ser 0.** Corrigido: espada e ritual tiram de 50% a 100% do dano base; flecha e chuva, de 70% a 100%.

---

## 9. Personagens, baú e níveis (ordem combinada)

1. [x] **Arqueiro e seleção de personagem:** fichas em `Player/personagens.gd` (para criar outro, basta uma ficha nova e, se o ataque for diferente, o código dele em `player.gd`). Arqueiro: 70% da vida, 70% do dano, +8% de velocidade, flecha de longe e chuva de flechas no lugar do ritual.
2. [x] **Baú e equipamentos:** um baú por fase num ponto aleatório; um item de cada tipo (arma, anel, acessório) equipado por vez.
   - Espada/arco flamejante (+25% de dano e queima), anel de rubi (1 de vida por abate), anel de esmeralda (+25% de ouro), amuleto sagrado (especial recarrega 20% mais rápido), botas do vento (+10% de velocidade), escudo do guardião (−15% de dano recebido).
   - Fichas dos itens em `Player/equipamentos.gd`; baú em `Misc/bau.tscn`; o lugar é sorteado em `systems/local_do_bau.gd`, só onde dá para chegar andando.
   - Item de um tipo já ocupado: o jogo pergunta se equipa ou guarda na mochila (`UI/mochila_ui.gd`, tecla I). Os itens valem só na partida.
   - Com os seis itens, o baú passa a dar três sacos de ouro.
3. [ ] **Nível do personagem:** ao comprar todos os upgrades, as barras da loja zeram, o que já foi ganho fica, cada compra passa a valer metade (5% → 2,5%) e o jogador escolhe 1 de 3 habilidades passivas. Velocidade limitada a +50% no total. Antes: medir o ouro ganho por fase (completar a loja custa 560).

---

## 10. Próximos passos pedidos depois do teste do baú

### Feito
- [x] **Esquiva:** rola cerca de 190 px sem tomar dano (`Player/esquiva.gd`). Recarga de 1,2 s no paladino e 1,8 s no arqueiro.
- [x] **Mochila, equilíbrio do arqueiro e inimigos mais fortes por fase** (seções 3 e 9).

### Invasor (feito)
`Enimes/invasor.tscn`, sorteado pelo `PhaseManager` (grupo "Invasor" no Inspector).
- **Quando:** a partir da fase 2, 35% de chance por fase, entre 40 s e 120 s. No máximo um por vez.
- **Aviso:** faixa "Um invasor se aproxima!", trompa grave, seta vermelha na borda da tela e barra de vida no topo (`UI/barra_chefe.gd`, pronta para os chefes: basta estar no grupo `chefes` e ter `nome`, `health` e `vida_maxima`).
- **Corpo:** goblin da tocha com o dobro do tamanho, avermelhado, com aura e fagulhas vermelhas. 15x a vida e 3x o dano de contato de um goblin da mesma fase (era 4x na proposta; castigava demais o paladino).
- **Ataque:** investida marcada no chão por 0,8 s; a mira trava nos últimos 0,45 s. Se bater numa parede, fica tonto por mais tempo.
- **Fim:** some quando a fase acaba. Derrotado, solta 5 sacos de ouro e um equipamento que o player ainda não tem (8 sacos se já tiver todos).
- **Medido com um bot que esquiva:** luta de 25 a 50 s.
- **Teste:** tecla V pelo editor chama o invasor.

### Goblin TNT em chamas (feito)
Queimando (espada ou arco flamejante), tem 20% de chance por segundo de acender as dinamites, o que dá perto de 50% numa queimadura inteira. O círculo vermelho acompanha o goblin por 0,8 s e explode num raio de 110 px: 15 de dano no player e 40 nos inimigos, crescendo com a fase. Se morrer antes, explode onde caiu. Ajustes no nó `Throw Dynamite` do `goblin_tnt.tscn`.

### Chefes (feito: Rei goblin)
`Enimes/rei_goblin.tscn`, chamado pelo `PhaseManager` (grupo "Chefe" no Inspector) nas fases 5, 10, 15... Invasor e chefes herdam de `Enimes/chefe.gd` (barra de vida, seta, aura, prêmio, voltar para perto).
- **Corpo:** goblin amarelo 2,6x maior, com coroa própria (`Enimes/coroa.png`) e aura dourada. 800 de vida na fase 1 da conta (1440 na fase 5, 2240 na 10).
- **Golpe em área:** círculo de 150 px marcado por 1,1 s.
- **Chuva de dinamites:** 9 marcas em volta do player, sempre com vão entre elas; 12 com metade da vida.
- **Chamado:** 4 goblins da tocha, a cada 18 s e só com até 2 dos anteriores vivos.
- **Contato:** só fere enquanto persegue. Parado (atacando ou cansado) é a hora de bater.
- **Metade da vida:** 35% mais rápido e ataca com mais frequência.
- **Regra da fase:** só termina quando ele morre. Aos 5 minutos ele entra em fúria (mais rápido, dano 1,5x) em vez de acabar a partida. Os inimigos comuns caem para 40% do limite.
- **Vitória:** os goblins fogem e há 8 s para recolher 12 sacos de ouro (18 sem item a dar) e um equipamento.
- **Medido com um bot na fase 5 (200 de ouro em upgrades):** luta de 80 a 160 s; paladino toma 170 a 285 de dano sem se curar de propósito, arqueiro em movimento 17 a 110.
- **Teste:** tecla B pelo editor termina a fase e deixa a próxima como fase de chefe.
- **Falta:** a passiva à escolha como prêmio (junta com os níveis, seção 9) e chefes diferentes nas fases 10 e 15.

### Artificer (feito)
Terceiro personagem, criado a partir da arte de referência do Wilson e redesenhado no traço do Tiny Swords por `tools/gerar_artificer.py` (arte própria, pode ir para o repositório).
- **Atributos:** 85% da vida e 65% do dano do paladino, mas golpeia a cada 0,42 s (o paladino, 0,6 s).
- **De perto:** adaga nas 8 direções.
- **De longe:** corvo mecânico fixo (`Misc/corvo_mecanico.gd`), que mergulha sozinho em quem estiver a até 270 px, com metade do dano de ataque.
- **Especial (Q):** dois robozinhos (`Misc/robozinho.gd`) acompanham e atiram por 12 s; o upgrade do especial aumenta o dano deles.
- **Esquiva:** cambalhota desenhada de lado, de frente (para baixo) e de costas (para cima).
- **Medido:** adaga 16 de dano por segundo + corvo 3, contra cerca de 19 do paladino.

### Habilidades na tecla E (feito)
Uma segunda habilidade por personagem, com recarga própria; no celular, um quarto botão acima do de ataque.
- **Paladino, anjos dourados** (`Misc/anjo.gd`, recarga 25 s): três anjos rodeiam o player por 10 s e mergulham nos inimigos. Cada golpe vale 25% do dano do ritual.
- **Arqueiro, cortina de fumaça** (`Misc/fumaca.gd`, recarga 18 s): abre onde ele está e fica 4 s. Cada inimigo que está ou entra nela fica atordoado por 2,5 s, uma vez. Chefes resistem.
- **Artificer, óleo inflamável** (`Misc/oleo.gd`, recarga 16 s): a poça reduz a velocidade dos inimigos à metade e, depois de 1,3 s, pega fogo por 4,5 s. O fogo também pode acender as dinamites dos goblins TNT.
- O dano dos anjos e do óleo cresce com o upgrade do especial.

### Fogo no player (feito)
Golpe de goblin com tocha e dinamite queimam por 3 s (1 de vida por segundo); o invasor e o Rei goblin, 2 por segundo, e cresce com a fase. O fogo não acumula, cada golpe renova o tempo, e **rolar apaga**. Valor por inimigo em `fogo_no_golpe`.

### Drops de carne (ajustado)
Por 100 goblins: carne de 18 para 8, carne dourada de 10 para 2. A quantidade de ouro não mudou.

### Mapa gélido (futuro)
- **Arte:** o Tiny Swords não tem terreno de neve. Opções: recolorir o terreno atual (grama para neve, água para gelo) ou procurar um pacote com licença compatível. A versão recolorida também não pode ir para o repositório.
- **Jogo:** gelo que escorrega (o `aceleracao` do player já permite), lago congelado no lugar das pontes, goblins com roupa de frio (recolor).
- **Código:** hoje o mapa está dentro de `main.tscn`. Primeiro separar o mapa do restante (player, HUD, sistemas) para poder trocar de cenário.
- **Quando entra:** depois do primeiro chefe, ou por escolha no menu.

### Passivas fixas dos personagens (feito)
Cada ficha de `Player/personagens.gd` tem uma passiva, mostrada na seleção e na loja.
- **Paladino, Armadura:** 15% menos dano recebido (já existia; agora aparece como passiva).
- **Arqueiro, Olho de águia:** +10% no dano da flecha. A chuva de flechas não muda.
- **Artificer, Engenhoso:** carne e poção rendem 30% a mais e os upgrades custam 5% menos. Como os preços vão de 5 a 23, o desconto mínimo é de 1 de ouro: completar a loja custa 520 em vez de 560.
- As passivas **à escolha** ao completar a loja (seção 9) continuam pendentes e somariam com estas.

### Acampamento e progresso salvo (feito, primeira versão)
Base entre as expedições, numa tela só (`Acampamento/acampamento.tscn`). Menu > Jogar > personagem > acampamento.
- **Casa:** recordes (expedições, fases vencidas, melhor fase), troca de personagem e volta ao menu.
- **Visual:** layout de sítio montado pelo Wilson: casa com a cozinha de forno no alto, trilha de pedras até a saída, canteiros entre cercas, lagos, gramado com fogueira e espantalho.
- **Horta:** 8 canteiros. Milho cresce em 2 fases vencidas (colhe 3), cenoura em 3 (colhe 2), nabo em 4 (colhe 2); cada colheita devolve 1 semente. (No código os ids ainda são "trigo" e "pimenta", dos saves antigos.) O relógio da horta são as fases vencidas em qualquer expedição.
- **Sementes:** saquinho com 4% de chance em cada goblin com tocha ou TNT, mais 3 do chefe. Jogo novo começa com 2 de milho, 2 de cenoura e um canteiro de milho pronto.
- **Cozinha:** pão de milho (2 milho, vida máxima +20), sopa de cenoura (2 cenoura + 1 milho, velocidade +12%), ensopado de nabo (2 nabo + 1 cenoura, dano +15%) e torta da colheita (2 milho + 1 cenoura + 1 nabo, 1 de vida a cada 3 s). Come-se um prato antes de partir; o bônus vale a expedição inteira.
- **Saída (fim da trilha):** começa a expedição na fase guardada. Ao fim de cada fase, a escolha: **voltar** (guarda todas as sementes e a próxima expedição começa na fase seguinte) ou **continuar** (loja e próxima fase).
- **3 vidas:** morrer ou abandonar pela pausa gasta uma vida, perde as sementes achadas na fase e recua uma fase. Sem vidas: metade das sementes e volta à fase 1.
- **Chefes:** a cada 5 fases, sorteio entre o Rei goblin e o Xamã goblin (`chefes` no PhaseManager).
- **Balanceamento:** veja `docs/balanceamento.md`.
- **Salvamento:** `systems/progresso.gd` (autoload `Progresso`) grava em `user://progresso.cfg` a cada mudança: despensa, horta, prato comido e recordes. A expedição em andamento não é salva: fechar o jogo no meio dela perde as sementes daquela expedição.
- **Pendente:** forja (melhorar equipamentos com recursos), salvar a expedição no meio, botão para apagar o progresso, mais receitas.
