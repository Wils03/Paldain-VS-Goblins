extends Node

#PROGRESSO SALVO (autoload "Progresso"): horta, despensa, pratos e recordes.
#Fica em user://progresso.cfg e é gravado a cada mudança, então fechar o jogo
#(ou o app no celular) não perde nada do acampamento.
#
#CICLO: acampamento -> expedição (fases) -> volta ao acampamento.
# - Sementes caem dos goblins e do chefe; plantadas, crescem a cada fase vencida.
# - A colheita vira pratos na cozinha. Comer um prato dá um bônus que vale a
#   expedição inteira seguinte (um prato por expedição).
# - Voltar depois de vencer o chefe leva todas as sementes achadas; morrer ou
#   abandonar a partida leva só a metade.
# - GAME OVER (acabaram as vidas): recomeça do zero, da fase 1 e com o
#   acampamento vazio (sem sementes, horta, colheita nem pratos). Os recordes ficam.
# - BOLSA: voltar vencendo também leva o ouro (menos a taxa de retorno) e os
#   equipamentos, que vão com o herói na próxima expedição. Morrer ou abandonar
#   perde todo o ouro e todos os equipamentos.

const ARQUIVO = "user://progresso.cfg";
#Rodando testes (--script), grava em outro arquivo (um por processo, apagado ao
#sair) para não mexer no jogo de verdade
const ARQUIVO_TESTE = "user://progresso_teste_%d.cfg";
const CANTEIROS = 8;

#fases = fases vencidas até poder colher; colheita = quantas saem do canteiro
#(e mais uma semente de volta, para a horta nunca parar)
#Os ids "trigo" e "pimenta" ficaram dos saves antigos: aparecem como milho e nabo
const SEMENTES = {
	"trigo": {"nome": "Milho", "fases": 2, "colheita": 3},
	"cenoura": {"nome": "Cenoura", "fases": 3, "colheita": 2},
	"pimenta": {"nome": "Nabo", "fases": 4, "colheita": 2},
};
const ORDEM_SEMENTES = ["trigo", "cenoura", "pimenta"];
#Chance de cada semente no saquinho que cai dos goblins
const PESO_SEMENTE = {"trigo": 5, "cenoura": 3, "pimenta": 2};

#Bônus: vida (soma na vida máxima), velocidade e dano (fração a mais),
#regeneracao (segundos para recuperar 1 de vida)
const PRATOS = {
	"pao": {"nome": "Pão de milho", "receita": {"trigo": 2}, "efeito": "vida máxima +20", "vida": 20.0},
	"sopa": {"nome": "Sopa de cenoura", "receita": {"cenoura": 2, "trigo": 1}, "efeito": "velocidade +12%", "velocidade": 0.12},
	"ensopado": {"nome": "Ensopado de nabo", "receita": {"pimenta": 2, "cenoura": 1}, "efeito": "dano +15%", "dano": 0.15},
	"torta": {"nome": "Torta da colheita", "receita": {"trigo": 2, "cenoura": 1, "pimenta": 1}, "efeito": "recupera 1 de vida a cada 3 s", "regeneracao": 3.0},
};
const ORDEM_PRATOS = ["pao", "sopa", "ensopado", "torta"];

#Ícones de 32 px (tools/recortar_acampamento.py): sacos de semente, colheitas e pratos
const ITENS = preload("res://Acampamento/sitio/itens.png");
const COLUNA_ICONE = {
	"semente_trigo": 0, "semente_cenoura": 1, "semente_pimenta": 2,
	"trigo": 3, "cenoura": 4, "pimenta": 5,
	"pao": 6, "sopa": 7, "ensopado": 8, "torta": 9,
};
#Pratos do Pixel Art Food Pack, quando a pasta existe (fora do repositório)
const PASTA_COMIDAS = "res://Addons/Comidas/%s.png";

var arquivo: String = ARQUIVO;
var sementes: Dictionary = {};
var colheita: Dictionary = {};
var pratos: Dictionary = {};
#Um dicionário por canteiro: {"semente": id ou "", "plantado_em": fases_vencidas no plantio}
var horta: Array = [];
#Comido na cozinha: vale para a próxima expedição
var prato_escolhido: String = "";
#O que vale na expedição em andamento
var prato_da_expedicao: String = "";
var em_expedicao: bool = false;
#Sementes achadas nesta expedição, ainda não guardadas
var sementes_da_expedicao: Dictionary = {};
#Sementes achadas na fase em andamento: só passam para a expedição quando ela
#é vencida (morrendo, elas se perdem)
var sementes_da_fase: Dictionary = {};
#Fase em que a próxima expedição começa (voltar ao acampamento guarda o ponto)
var fase_inicial: int = 1;
#Vidas: cada morte volta ao acampamento e recua uma fase; sem vidas, recomeça da fase 1
const VIDAS = 3;
var vidas: int = VIDAS;
#BOLSA guardada no acampamento: ouro e equipamentos ({tipo: id} e a mochila)
const TAXA_RETORNO = 10;
var ouro: int = 0;
var equipados: Dictionary = {};
var mochila: Array = [];
#O que saiu do acampamento na expedição em andamento (fora do save: fechar o
#jogo no meio da expedição conta como abandonar)
var ouro_da_expedicao: int = 0;
var equipados_da_expedicao: Dictionary = {};
var mochila_da_expedicao: Array = [];
#Cenário escolhido na saída do acampamento (systems/cenarios.gd)
var cenario: String = "campos";
#Recordes. fases_vencidas também é o relógio da horta
var fases_vencidas: int = 0;
var expedicoes: int = 0;
var melhor_fase: int = 0;

func _ready():
	if "--script" in OS.get_cmdline_args():
		arquivo = ARQUIVO_TESTE % OS.get_process_id();
	else:
		trazer_save_do_nome_antigo();
	carregar();

#O jogo se chamava "Paladin vs Goblins" e, no PC, o Godot guarda os dados numa
#pasta com o nome do jogo. Na primeira vez com o nome novo, copia o progresso e
#os volumes da pasta antiga (o Settings carrega depois deste autoload)
const NOME_ANTIGO = "Paladin vs Goblins";
const ARQUIVOS_SALVOS = ["progresso.cfg", "settings.cfg"];

func trazer_save_do_nome_antigo():
	var pasta_nova = OS.get_user_data_dir();
	var pasta_antiga = pasta_nova.get_base_dir().path_join(NOME_ANTIGO);
	if pasta_antiga == pasta_nova or not DirAccess.dir_exists_absolute(pasta_antiga): return
	for nome in ARQUIVOS_SALVOS:
		var de = pasta_antiga.path_join(nome);
		var para = pasta_nova.path_join(nome);
		if FileAccess.file_exists(de) and not FileAccess.file_exists(para):
			DirAccess.copy_absolute(de, para);

func _exit_tree():
	if arquivo != ARQUIVO:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo));

static func icone(nome: String) -> Texture2D:
	if nome in PRATOS and ResourceLoader.exists(PASTA_COMIDAS % nome):
		return load(PASTA_COMIDAS % nome);
	var atlas = AtlasTexture.new();
	atlas.atlas = ITENS;
	atlas.region = Rect2(COLUNA_ICONE.get(nome, 0) * 32, 0, 32, 32);
	return atlas;

#region SALVAR
#Jogo novo: algumas sementes e um canteiro de trigo pronto para colher
func comecar_do_zero():
	sementes = {"trigo": 2, "cenoura": 2};
	colheita = {};
	pratos = {};
	horta = [];
	for i in CANTEIROS:
		horta.append({"semente": "", "plantado_em": 0});
	horta[0] = {"semente": "trigo", "plantado_em": -SEMENTES.trigo.fases};
	prato_escolhido = "";
	prato_da_expedicao = "";
	em_expedicao = false;
	sementes_da_expedicao = {};
	fases_vencidas = 0;
	fase_inicial = 1;
	vidas = VIDAS;
	cenario = "campos";
	ouro = 0;
	equipados = {};
	mochila = [];
	expedicoes = 0;
	melhor_fase = 0;

func carregar():
	comecar_do_zero();
	var config = ConfigFile.new();
	if config.load(arquivo) != OK: return
	sementes = config.get_value("despensa", "sementes", sementes);
	colheita = config.get_value("despensa", "colheita", colheita);
	pratos = config.get_value("despensa", "pratos", pratos);
	prato_escolhido = str(config.get_value("despensa", "prato_escolhido", ""));
	var salva: Array = config.get_value("horta", "canteiros", horta);
	for i in mini(salva.size(), CANTEIROS):
		horta[i] = salva[i];
	fases_vencidas = int(config.get_value("recordes", "fases_vencidas", 0));
	expedicoes = int(config.get_value("recordes", "expedicoes", 0));
	melhor_fase = int(config.get_value("recordes", "melhor_fase", 0));
	fase_inicial = maxi(1, int(config.get_value("expedicao", "fase_inicial", 1)));
	vidas = clampi(int(config.get_value("expedicao", "vidas", VIDAS)), 1, VIDAS);
	cenario = str(config.get_value("expedicao", "cenario", "campos"));
	if not cenario in Cenarios.LISTA: cenario = "campos";
	ouro = maxi(0, int(config.get_value("bolsa", "ouro", 0)));
	equipados = config.get_value("bolsa", "equipados", {});
	mochila = config.get_value("bolsa", "mochila", []);

func salvar():
	var config = ConfigFile.new();
	config.set_value("despensa", "sementes", sementes);
	config.set_value("despensa", "colheita", colheita);
	config.set_value("despensa", "pratos", pratos);
	config.set_value("despensa", "prato_escolhido", prato_escolhido);
	config.set_value("horta", "canteiros", horta);
	config.set_value("recordes", "fases_vencidas", fases_vencidas);
	config.set_value("recordes", "expedicoes", expedicoes);
	config.set_value("recordes", "melhor_fase", melhor_fase);
	config.set_value("expedicao", "fase_inicial", fase_inicial);
	config.set_value("expedicao", "vidas", vidas);
	config.set_value("expedicao", "cenario", cenario);
	config.set_value("bolsa", "ouro", ouro);
	config.set_value("bolsa", "equipados", equipados);
	config.set_value("bolsa", "mochila", mochila);
	config.save(arquivo);

func apagar_tudo():
	comecar_do_zero();
	salvar();
#endregion

#region HORTA
func quantidade(lista: Dictionary, id: String) -> int:
	return int(lista.get(id, 0));

func plantar(canteiro: int, semente: String) -> bool:
	if horta[canteiro].semente != "" or quantidade(sementes, semente) <= 0: return false
	sementes[semente] -= 1;
	horta[canteiro] = {"semente": semente, "plantado_em": fases_vencidas};
	salvar();
	return true;

#Fases que faltam para colher (0 = pronto)
func fases_para_colher(canteiro: int) -> int:
	var c = horta[canteiro];
	if c.semente == "": return 0
	return maxi(SEMENTES[c.semente].fases - (fases_vencidas - int(c.plantado_em)), 0);

func pronto(canteiro: int) -> bool:
	return horta[canteiro].semente != "" and fases_para_colher(canteiro) == 0;

#Fase do desenho da planta: 0 broto ... 3 madura
func estagio(canteiro: int) -> int:
	var c = horta[canteiro];
	if c.semente == "": return -1
	var total = float(SEMENTES[c.semente].fases);
	var passou = total - fases_para_colher(canteiro);
	return 3 if passou >= total else clampi(int(passou / total * 3.0), 0, 2);

#Devolve quanto colheu (0 = ainda não estava pronto)
func colher(canteiro: int) -> int:
	if not pronto(canteiro): return 0
	var id: String = horta[canteiro].semente;
	var n: int = SEMENTES[id].colheita;
	colheita[id] = quantidade(colheita, id) + n;
	sementes[id] = quantidade(sementes, id) + 1;
	horta[canteiro] = {"semente": "", "plantado_em": 0};
	salvar();
	return n;
#endregion

#region COZINHA
func pode_cozinhar(prato: String) -> bool:
	var receita: Dictionary = PRATOS[prato].receita;
	for id in receita:
		if quantidade(colheita, id) < receita[id]: return false
	return true;

func cozinhar(prato: String) -> bool:
	if not pode_cozinhar(prato): return false
	var receita: Dictionary = PRATOS[prato].receita;
	for id in receita:
		colheita[id] -= receita[id];
	pratos[prato] = quantidade(pratos, prato) + 1;
	salvar();
	return true;

#Come agora para valer na próxima expedição. Se já tinha comido outro, ele
#volta para a despensa (um prato por expedição)
func comer(prato: String) -> bool:
	if quantidade(pratos, prato) <= 0 or prato == prato_escolhido: return false
	if prato_escolhido != "":
		pratos[prato_escolhido] = quantidade(pratos, prato_escolhido) + 1;
	pratos[prato] -= 1;
	prato_escolhido = prato;
	salvar();
	return true;
#endregion

#region EXPEDIÇÃO
func iniciar_expedicao():
	prato_da_expedicao = prato_escolhido;
	prato_escolhido = "";
	em_expedicao = true;
	sementes_da_expedicao = {};
	sementes_da_fase = {};
	#A bolsa sai do acampamento junto com o herói
	ouro_da_expedicao = ouro;
	equipados_da_expedicao = equipados.duplicate();
	mochila_da_expedicao = mochila.duplicate();
	ouro = 0;
	equipados = {};
	mochila = [];
	expedicoes += 1;
	salvar();

func pegar_semente(id: String, n: int = 1):
	sementes_da_fase[id] = quantidade(sementes_da_fase, id) + n;

func sortear_semente() -> String:
	var total = 0;
	for id in PESO_SEMENTE: total += PESO_SEMENTE[id];
	var r = randi() % total;
	for id in PESO_SEMENTE:
		r -= PESO_SEMENTE[id];
		if r < 0: return id
	return ORDEM_SEMENTES[0];

#Cada fase vencida conta para a horta e para o recorde
func fase_concluida(fase: int):
	for id in sementes_da_fase:
		sementes_da_expedicao[id] = quantidade(sementes_da_expedicao, id) + sementes_da_fase[id];
	sementes_da_fase = {};
	fases_vencidas += 1;
	melhor_fase = maxi(melhor_fase, fase);
	salvar();

#Volta ao acampamento depois de vencer a fase: leva tudo e a próxima expedição
#começa na fase seguinte. ouro_na_bolsa, equipados_agora e mochila_agora: o que
#o herói tem ao voltar (o ouro paga a taxa de retorno)
func voltar_vencendo(fase: int, ouro_na_bolsa: int = 0, equipados_agora: Dictionary = {}, mochila_agora: Array = []) -> Dictionary:
	fase_inicial = fase + 1;
	ouro = ouro_que_volta(ouro_na_bolsa);
	equipados = equipados_agora.duplicate();
	mochila = mochila_agora.duplicate();
	return concluir_expedicao(true);

#Morreu (ou desistiu) na fase: perde o que achou nela. Com vidas sobrando, leva
#o resto e recua uma fase; na última vida leva a metade e recomeça da fase 1
func morrer(fase: int) -> Dictionary:
	sementes_da_fase = {};
	#Perde a bolsa inteira (o que estava guardado já saiu com o herói)
	ouro = 0;
	equipados = {};
	mochila = [];
	vidas -= 1;
	if vidas > 0:
		fase_inicial = maxi(1, fase - 1);
		return concluir_expedicao(true);
	#Game over: as sementes achadas se perdem e o acampamento recomeça do zero
	vidas = VIDAS;
	fase_inicial = 1;
	var resultado = concluir_expedicao(false, true);
	esvaziar_acampamento();
	return resultado;

#Acampamento vazio depois do game over: sem sementes, horta, colheita nem
#pratos (diferente do jogo novo, que dá umas sementes para começar)
func esvaziar_acampamento():
	sementes = {};
	colheita = {};
	pratos = {};
	horta = [];
	for i in CANTEIROS:
		horta.append({"semente": "", "plantado_em": 0});
	prato_escolhido = "";
	salvar();

#Fim da expedição. inteira = leva todas as sementes; senão leva a metade
#(ou nenhuma, com perde_todas). Devolve {semente: [guardadas, achadas]}
func concluir_expedicao(inteira: bool, perde_todas := false) -> Dictionary:
	var resultado = {};
	for id in sementes_da_expedicao:
		var achadas: int = sementes_da_expedicao[id];
		var guardadas: int = 0 if perde_todas else (achadas if inteira else achadas / 2);
		sementes[id] = quantidade(sementes, id) + guardadas;
		resultado[id] = [guardadas, achadas];
	sementes_da_expedicao = {};
	sementes_da_fase = {};
	em_expedicao = false;
	prato_da_expedicao = "";
	ouro_da_expedicao = 0;
	equipados_da_expedicao = {};
	mochila_da_expedicao = [];
	salvar();
	return resultado;

#Ouro que chega ao acampamento depois de pagar a taxa de retorno
static func ouro_que_volta(ouro_na_bolsa: int) -> int:
	return maxi(ouro_na_bolsa - TAXA_RETORNO, 0);

#Quantos equipamentos estão guardados na bolsa
func total_de_equipamentos() -> int:
	return equipados.size() + mochila.size();

#Texto curto do resultado, ex.: "3 de 5 sementes guardadas"
static func texto_do_resultado(resultado: Dictionary) -> String:
	var guardadas = 0;
	var achadas = 0;
	for id in resultado:
		guardadas += resultado[id][0];
		achadas += resultado[id][1];
	if achadas == 0: return "Nenhuma semente encontrada"
	if guardadas == achadas: return "%d semente%s guardada%s" % [achadas, "s" if achadas > 1 else "", "s" if achadas > 1 else ""]
	return "%d de %d sementes guardadas" % [guardadas, achadas];
#endregion
