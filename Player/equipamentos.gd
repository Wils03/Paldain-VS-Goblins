class_name Equipamentos
extends Node

#EQUIPAMENTOS do player (nó "Equipamentos" dentro do Player), achados nos baús.
#Usa um item de cada tipo por vez (arma, anel e acessório) e guarda os outros na
#mochila (tela em UI/mochila_ui.gd). Valem só na partida.
#Para criar outro item, basta uma ficha nova em DEFINICOES (e o ícone).

signal mudou

const ARMA = "arma";
const ANEL = "anel";
const ACESSORIO = "acessorio";
const TIPOS = [ARMA, ANEL, ACESSORIO];

#Efeitos que um item pode ter:
# dano, velocidade, ouro ... bônus em fração (0.25 = +25%)
# recarga .................. quanto a recarga do especial diminui
# protecao ................. quanto do dano recebido é evitado
# vida_por_abate ........... vida curada a cada inimigo derrotado
# queimadura ............... dano por segundo do fogo, em fração do dano de ataque
#Os ícones usam preload para ficarem sempre na memória: a tela só os desenha, e um
#ícone descarregado vira um quadrado branco.
const DEFINICOES = {
	"espada_flamejante": {
		"tipo": ARMA, "nome": "Espada flamejante", "nome_arco": "Arco flamejante", "nome_adaga": "Adaga flamejante",
		"efeito": "+25% de dano e queima",
		"icone": preload("res://UI/icons/itens/espada_flamejante.png"),
		"icone_arco": preload("res://UI/icons/itens/arco_flamejante.png"),
		"icone_adaga": preload("res://UI/icons/itens/adaga_flamejante.png"),
		"dano": 0.25, "queimadura": 0.12,
	},
	"anel_rubi": {
		"tipo": ANEL, "nome": "Anel de rubi", "efeito": "+1 de vida por abate",
		"icone": preload("res://UI/icons/itens/anel_rubi.png"), "vida_por_abate": 1,
	},
	"anel_esmeralda": {
		"tipo": ANEL, "nome": "Anel de esmeralda", "efeito": "+25% de ouro",
		"icone": preload("res://UI/icons/itens/anel_esmeralda.png"), "ouro": 0.25,
	},
	"amuleto_sagrado": {
		"tipo": ACESSORIO, "nome": "Amuleto sagrado", "efeito": "-20% na recarga do especial",
		"icone": preload("res://UI/icons/itens/amuleto_sagrado.png"), "recarga": 0.2,
	},
	"botas_do_vento": {
		"tipo": ACESSORIO, "nome": "Botas do vento", "efeito": "+10% de velocidade",
		"icone": preload("res://UI/icons/itens/botas_do_vento.png"), "velocidade": 0.1,
	},
	"escudo_do_guardiao": {
		"tipo": ACESSORIO, "nome": "Escudo do guardião", "efeito": "-15% de dano recebido",
		"icone": preload("res://UI/icons/itens/escudo_do_guardiao.png"), "protecao": 0.15,
	},
};

#No sorteio do baú, um item para um espaço vazio tem mais chance do que uma troca
const PESO_ESPACO_VAZIO = 3.0;

#tipo -> id do item equipado
var equipados: Dictionary = {};
#Ids dos itens guardados
var mochila: Array[String] = [];
#Ouro e dano são números inteiros e pequenos (moeda = 1, golpe = 1), então a
#fração do bônus se acumula até completar 1
var sobra_ouro: float = 0.0;
var sobra_protecao: float = 0.0;

@onready var player: Node = get_parent();

func _ready():
	GameManager.inimigo_derrotado.connect(ao_derrotar_inimigo);

#Item equipado neste tipo ("" = nenhum)
func equipado(tipo: String) -> String:
	return equipados.get(tipo, "");

#Equipa; o item que estava no lugar vai para a mochila
func equipar(id: String):
	var tipo = DEFINICOES[id].tipo;
	var antigo = equipado(tipo);
	if antigo == id: return
	mochila.erase(id);
	if antigo != "":
		mochila.append(antigo);
	equipados[tipo] = id;
	player.get_node("Upgrades").aplicar();
	mudou.emit();

func guardar(id: String):
	if possui(id): return
	mochila.append(id);
	mudou.emit();

func possui(id: String) -> bool:
	return id in mochila or id in equipados.values();

#Soma de um efeito em todos os itens equipados
func bonus(efeito: String) -> float:
	var total = 0.0;
	for id in equipados.values():
		total += DEFINICOES[id].get(efeito, 0.0);
	return total;

#Sorteia um item que o player ainda não tem ("" = já tem todos)
func sortear() -> String:
	var candidatos = [];
	var total = 0.0;
	#O que está caído no chão conta como do player (baú e invasor na mesma fase)
	var no_chao = get_tree().get_nodes_in_group(EquipamentoItem.GRUPO).map(func(item): return item.id);
	for id in DEFINICOES:
		if possui(id) or id in no_chao: continue
		var atual = equipado(DEFINICOES[id].tipo);
		var peso = PESO_ESPACO_VAZIO if atual == "" else 1.0;
		candidatos.append([id, peso]);
		total += peso;
	if candidatos.is_empty(): return ""
	var roll = randf() * total;
	for candidato in candidatos:
		roll -= candidato[1];
		if roll <= 0.0: return candidato[0];
	return candidatos.back()[0];

#region EFEITOS
func ouro_com_bonus(valor: int) -> int:
	var exato = valor * (1.0 + bonus("ouro")) + sobra_ouro;
	#O 0.001 evita perder 1 de ouro por erro de arredondamento
	var inteiro = floori(exato + 0.001);
	sobra_ouro = maxf(exato - inteiro, 0.0);
	return inteiro;

func dano_reduzido(valor: int) -> int:
	#A armadura do personagem soma com o escudo do guardião
	sobra_protecao += valor * (bonus("protecao") + player.personagem.protecao);
	var evitado = mini(floori(sobra_protecao + 0.001), valor);
	sobra_protecao = maxf(sobra_protecao - evitado, 0.0);
	return valor - evitado;

#Dano por segundo do fogo (0 = a arma não queima)
func dano_da_queimadura() -> float:
	return player.attack_player * bonus("queimadura");

func ao_derrotar_inimigo():
	var vida = roundi(bonus("vida_por_abate"));
	if vida > 0 and player.health > 0 and player.health < player.max_health:
		player.heal(vida);
#endregion

#region TEXTOS E ÍCONES (a arma muda conforme o personagem)
#Campo próprio da arma do personagem ("nome_arco", "icone_adaga"...) ou o comum
static func conforme_a_arma(id: String, campo: String):
	var ficha = DEFINICOES[id];
	return ficha.get(campo + "_" + Personagens.ficha(Settings.personagem).ataque, ficha[campo]);

static func nome(id: String) -> String:
	return conforme_a_arma(id, "nome");

static func icone(id: String) -> Texture2D:
	return conforme_a_arma(id, "icone");
#endregion
