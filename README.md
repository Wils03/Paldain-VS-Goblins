# Expedição às Terras Selvagens

## Descrição
Expedição às Terras Selvagens é um emocionante jogo que desafia os jogadores a eliminar o máximo possível das hordas de criaturas (goblins, esqueletos de gelo, yetis e outras) que surgem pelo caminho. O jogo se chamava *Paladin vs Goblins*; mudou de nome quando chegaram os outros heróis e as outras criaturas. Mergulhe em um ambiente dinâmico e teste suas habilidades e estratégias enquanto enfrenta inimigos desafiadores!

### Destaques
- Hordas que crescem com o tempo, em ondas.
- Goblins com tocha, goblins TNT que arremessam dinamite à distância, peões e ovelhas.
- **Invasor:** a partir da fase 2, um goblin gigante e avermelhado pode aparecer a qualquer momento. Esquive-se da investida marcada no chão e derrote-o para ganhar ouro e um equipamento.
- **Chefes:** nas fases 5, 10, 15... um chefe sorteado chega. O **Rei goblin** marca círculos vermelhos e joga dinamites; o **Xamã goblin** luta de longe com bolas e círculos de fogo, chama goblins e some quando você chega perto. Derrote-o para terminar a fase; se passarem 5 minutos, ele entra em fúria.
- **Vidas:** cada expedição tem 3 vidas. Morrendo, você volta ao acampamento, recua uma fase e perde o que achou nela; sem vidas, recomeça da fase 1. Voltar ao acampamento depois de vencer uma fase guarda o ponto: a próxima expedição começa na fase seguinte.
- **Bolsa:** voltando ao acampamento depois de vencer uma fase, o herói leva o ouro (pagando 10 de ouro de taxa de retorno) e todos os equipamentos, que vão com ele na próxima expedição. Morrendo ou abandonando a partida, perde todo o ouro e todos os equipamentos.
- Goblin TNT pegando fogo pode **explodir** e ferir todos em volta, inclusive você.
- **Casas dos goblins** que soltam inimigos sem parar: destrua-as para frear a horda, mas cuidado com os **reparadores**, que tentam reconstruí-las.
- **Três personagens:** o paladino luta de perto e tem o ritual sagrado; o arqueiro ataca de longe e tem a chuva de flechas; o Artificer usa adaga, tem um corvo mecânico que ataca sozinho e monta robozinhos.
- **Habilidades (tecla E):** anjos dourados que lutam ao lado do paladino, cortina de fumaça do arqueiro que atordoa, e óleo inflamável do Artificer que deixa lento e pega fogo.
- **Fogo e gelo:** os golpes dos goblins têm 50% de chance de pôr fogo no jogador (rolar apaga); os do esqueleto de gelo e do yeti (e a bola de neve) têm 50% de chance de congelar, deixando o jogador azulado e com metade da velocidade por alguns segundos.
- **Yeti regenera:** recupera 1% da vida a cada 10 segundos (pisca verde).
- **Acampamento:** entre as expedições, plante sementes de milho, cenoura e nabo que caem dos goblins, colha e cozinhe pratos que dão bônus para a próxima expedição (vida, velocidade, dano ou regeneração). O progresso fica salvo.
- **Cenários:** na saída do acampamento você escolhe onde será a expedição: **Campos** (grama e areia), **Neve** (neve, gelo, pinheiros nevados e cabanas cobertas de neve) ou **Fazenda** (pasto verde, abóboras). Na neve e na fazenda há coelhos que fogem quando você chega perto. Na neve, além dos goblins, aparecem **esqueletos de gelo** com lança (rápidos e frágeis; de vez em quando param, marcam uma faixa azul no chão e dão um dash — dá para esquivar) e, a partir do minuto 3, um **yeti** (lento e resistente: bate forte de perto e, de longe, joga bolas de neve em linha reta — dá para sair da frente ou esquivar).
- **Passivas:** o paladino recebe 15% menos dano, as flechas do arqueiro causam 10% mais dano e, com o Artificer, carne e poção rendem 30% a mais e os upgrades custam 5% menos (no mínimo 1 de ouro).
- **Baú em cada fase** com armas, anéis e acessórios: use um de cada tipo e guarde os outros na mochila. As armas elementais mudam conforme o herói (espada, arco ou adaga): **flamejante** (queima), **de gelo** (35% de chance de congelar o inimigo, que fica lento) e **do trovão** (20% de chance de paralisar o inimigo por um instante; chefes resistem). Os ícones de gelo e trovão são gerados por `tools/gerar_icones_elementais.py` a partir dos flamejantes.
- **Esquiva:** role para atravessar a horda sem tomar dano. A cada fase os inimigos têm mais vida e dano.
- Ouro, bifes de cura e bife dourado deixados pelos inimigos.
- Se o paladino se descuidar, pode ficar **cercado** pela horda.

## Desenvolvimento
Este jogo foi desenvolvido utilizando a Godot Engine e programação em GDScript, garantindo uma jogabilidade fluida e envolvente.

- **Engine:** Godot Engine 4.6 (projeto iniciado na 4.2)
- **Linguagem:** GDScript

## Instalação
Não se preocupe com a instalação! Para jogar, basta acessar o link abaixo e clicar em "Run Game":
[Expedição às Terras Selvagens](https://formigon.itch.io/paladins-vs-goblins)

### Rodar pelo código-fonte
1. Instale a [Godot Engine 4.6](https://godotengine.org/download).
2. Clone este repositório.
3. **Baixe a arte do jogo** (não vem no repositório, veja abaixo).
4. Abra o arquivo `project.godot` no Godot e aperte **F5** para jogar.

#### Arte do Tiny Swords (obrigatório)
A licença do [Tiny Swords](https://pixelfrog-assets.itch.io/tiny-swords) não permite redistribuir os arquivos, então eles não estão neste repositório:
1. Baixe o pacote grátis em [pixelfrog-assets.itch.io/tiny-swords](https://pixelfrog-assets.itch.io/tiny-swords).
2. Extraia e copie o **conteúdo** da pasta `Tiny Swords (Update 010)` para `Addons/Tiny Swords/` dentro do projeto. Devem ficar as pastas `Deco`, `Effects`, `Factions`, `Resources`, `Terrain` e `UI` diretamente dentro de `Addons/Tiny Swords/`.
3. Abra o projeto no Godot: ele importa as imagens sozinho.

#### Pratos do Pixel Art Food Pack (opcional)
Os ícones dos pratos vêm do *Pixel Art Food Pack*, que também não está no repositório. Sem ele, o jogo usa os ícones próprios de `Acampamento/itens.png`. Para usar os do pacote, copie `Toast.png`, `Carrot stew.png`, `Tomato stew.png` e `Jam pastrie.png` para `Addons/Comidas/` com os nomes `pao.png`, `sopa.png`, `ensopado.png` e `torta.png`.

### Gerar o executável
No Godot: **Projeto > Exportar > Windows Desktop > Exportar Projeto**. O executável sai em `exports/windows/ExpedicaoTerrasSelvagens.exe` (a pasta `exports/` não vai para o repositório). É preciso ter os *modelos de exportação* da versão 4.6.2 instalados (**Editor > Gerenciar Modelos de Exportação**).

## Uso
### Controles
| Ação | Teclado / mouse | Controle |
|---|---|---|
| Mover | WASD ou setas | Direcional / analógico esquerdo |
| Atacar na direção do cursor (o arqueiro segura o clique para mirar e solta para atirar) | Clique esquerdo | — |
| Especial (ritual sagrado / chuva de flechas / robozinhos; o arqueiro segura o Q para mirar a chuva e solta para lançar) | Q | — |
| Habilidade (anjos / fumaça / óleo; o artificer segura o E para mirar o óleo e solta para jogar) | E | — |
| Esquivar (rolar) | Espaço ou Shift | — |
| Mochila de equipamentos | I | — |
| Pausar / continuar | ESC | — |

No celular (versão Android), o arqueiro e o artificer também miram: arraste o dedo a partir do botão do ataque, do especial ou da habilidade e solte para atirar. Voltar o dedo para o botão antes de soltar cancela; um toque sem arrastar usa o alvo automático.

### Volume
No menu principal (botão **Volume**) ou na pausa (**ESC**) é possível ajustar separadamente: **Geral, Música, Efeitos, Ambiente e Diálogo**. Os valores ficam salvos entre as sessões.

## Créditos e fontes

### Criação
- **Wilson Lemos (Formigon)** — criação, game design e programação.
  [itch.io](https://formigon.itch.io/paladins-vs-goblins) · [LinkedIn](https://www.linkedin.com/in/wil-lemos)

### Engine
- **[Godot Engine](https://godotengine.org)** — Juan Linietsky, Ariel Manzur e os contribuidores da Godot. Licença MIT.

### Arte
- **[Tiny Swords](https://pixelfrog-assets.itch.io/tiny-swords)** — por **Pixel Frog**. Personagens (paladino, goblins com tocha, goblins TNT, pawns, ovelhas), construções, terreno, árvores, pedras na água, recursos (ouro, bife), efeitos (explosão, fogo, caveira) e elementos de interface (botões, banners, fitas). Pacotes usados: *Tiny Swords (Update 010)*; o *Tiny Swords (Free Pack)* foi consultado como referência.
  Consulte a página do pacote para os termos de uso: o pacote pode ser usado em projetos, mas os arquivos de arte em si não devem ser revendidos ou redistribuídos como pacote de assets.
- **Artificer, corvo mecânico, robozinhos, anjos, cambalhotas do paladino e do arqueiro, coroa do Rei goblin e ícones dos pratos** — arte própria do projeto, desenhada para combinar com o Tiny Swords (`tools/gerar_artificer.py`, `tools/gerar_rolagens.py` e `tools/gerar_acampamento.py`).
- **Arte do acampamento** (casa, cozinha, canteiros e plantas, árvores, lagos, cercas e enfeites) — folha feita pelo Wilson (`tools/arte_acampamento/`), recortada por `tools/recortar_acampamento.py`.
- **Arte dos cenários de neve e fazenda e o coelho** — folhas feitas pelo Wilson (`tools/arte_outros_terrenos/`), recortadas por `tools/recortar_cenarios.py` no formato das folhas do Tiny Swords. O chão da fazenda usa o formato das bordas do Tiny Swords e por isso não está no repositório: depois de colocar o Tiny Swords, rode `python tools/recortar_cenarios.py` na pasta do projeto.
- **Esqueleto de gelo e yeti** — folhas feitas pelo Wilson (`tools/arte_inimigos/`), refeitas por `tools/recortar_inimigos.py`: tamanho dos goblins, paleta curta, contorno e sombra no estilo do Tiny Swords. Os dois andam e atacam com as folhas próprias de cada animação (fundo magenta); o arremesso da bola de neve do yeti é montado com os quadros da pancada (braços erguidos segurando a bola e o soco para a frente).
- **Fogueira do acampamento** — *Tiny Neighbors: Garden Expedition*, de PtDesigns (CC0), com a paleta do Tiny Swords (`tools/gerar_acampamento_cozy.py`).
- **Pixel Art Food Pack** — ícones do pão, da sopa de cenoura, do ensopado e da torta. Não incluído no repositório.
- **[Particle Pack](https://kenney.nl/assets/particle-pack)** — por **Kenney** (kenney.nl). Licença **CC0** (domínio público). Texturas `circle_03`, `light_02` e `magic_02`, usadas no efeito do ritual sagrado.

### Música
Todas as músicas foram **geradas por inteligência artificial com o [Suno](https://suno.com)** (Suno, Inc.), a partir de prompts escritos para o jogo (veja [`docs/prompts_suno.md`](docs/prompts_suno.md)):

| Faixa | Arquivo | Uso |
|---|---|---|
| Tema do menu | `Audio/music/title_theme.mp3` | Menu principal |
| Loop principal (2 variações) | `Audio/music/gameplay_loop_1.mp3`, `gameplay_loop_2.mp3` | Durante a partida |
| Onda intensa | `Audio/music/wave_intense.mp3` | Quando a horda fica grande |
| Game Over | `Audio/music/game_over.mp3` | Tela de derrota |
| Acampamento | `Audio/music/camping.mp3` | No acampamento, entre as expedições |
| Neve | `Audio/music/snow ambient.mp3` | No lugar do loop principal, no cenário de neve |
| Invasor | `Audio/music/invasor.mp3` | Enquanto o invasor está vivo |
| Luta de chefe (2 versões) | `Audio/music/boss fight.mp3`, `boss fight 2.mp3` | Enquanto um chefe está vivo (sorteada a cada luta) |

> Os direitos de uso das músicas seguem os [termos do Suno](https://suno.com/terms) e o plano da conta usada na geração (o uso comercial depende do plano).

### Efeitos sonoros
Os efeitos sonoros (espada, impactos, morte dos goblins e da ovelha, dinamite, explosões, casas, ritual, ouro, cura e interface) foram **sintetizados por código dentro do próprio projeto**, em estilo retrô 8-bit, pelo script [`tools/gerar_sfx.gd`](tools/gerar_sfx.gd). **Nenhuma biblioteca externa de sons foi usada.** Para recriá-los, dê dois cliques em [`tools/gerar_sfx.bat`](tools/gerar_sfx.bat).

### Fontes (tipografia)
- Interface do jogo: fontes do sistema (*Berlin Sans FB*, *Cursive*, *Sans-Serif*) e a fonte padrão da Godot. Nenhum arquivo de fonte está incluído no projeto; se a fonte não existir no computador, a Godot usa uma substituta.

### Ferramentas e assistência
- **[Claude](https://claude.com) (Anthropic)**, via Claude Code — assistência no desenvolvimento: recuperação das cenas a partir da build publicada, sistema de spawn, goblin TNT, casas destrutíveis e reparador, colisões, menus, sistema de áudio e síntese dos efeitos sonoros.

## Contribuição
Sua contribuição é muito importante! Agradecemos por suas sugestões e feedback, que são essenciais para o aprimoramento do jogo.

## Licença
O código deste projeto está licenciado sob a Licença Pública, permitindo que você jogue e compartilhe à vontade!

Os recursos de terceiros mantêm as suas próprias licenças (veja **Créditos e fontes** acima): Tiny Swords (Pixel Frog), Pixel Art Food Pack, Tiny Neighbors (PtDesigns, CC0), Particle Pack (Kenney, CC0), músicas geradas no Suno e a Godot Engine (MIT).

## Contato
Para mais informações ou feedback, sinta-se à vontade para entrar em contato pelo LinkedIn:  
[Wilson Lemos](https://www.linkedin.com/in/wil-lemos)

Divirta-se jogando!
