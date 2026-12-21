class_name PhaseManager
extends Node

#FASES: cada fase dura um tempo fixo. Ao terminar, os inimigos somem, o ouro
#que ficou no chão é recolhido, o player volta ao início e abre a loja
#(com o jogo pausado). Ao sair da loja, começa a próxima fase.
#Ao fim de cada fase, o jogador escolhe entre continuar e voltar ao acampamento.

const GROUP = "phase_manager";

#Duração de uma fase normal (segundos)
@export var duracao_fase: float = 180.0;
#Duração máxima de uma fase de boss (segundos)
@export var duracao_fase_boss: float = 300.0;
#Tempo para comprar na loja entre as fases (segundos)
@export_range(30, 60, 5, "suffix:s") var tempo_loja: float = 45.0;
@export var shop_scene: PackedScene;
#Baú com um equipamento, um por fase (vazio = fases sem baú)
@export var bau_scene: PackedScene = preload("res://Misc/bau.tscn");

@export_category("Dificuldade por fase")
#Quanto os inimigos ganham a cada fase, sobre o valor da fase 1
@export_range(0, 100, 5, "suffix:%") var vida_por_fase: int = 20;
@export_range(0, 100, 5, "suffix:%") var dano_por_fase: int = 30;

@export_category("Invasor")
#Goblin gigante num momento aleatório da fase (vazio = sem invasor)
@export var invasor_scene: PackedScene = preload("res://Enimes/invasor.tscn");
@export var fase_do_primeiro_invasor: int = 2;
@export_range(0, 100, 5, "suffix:%") var chance_invasor: int = 35;
#Segundos desde o começo da fase em que ele pode aparecer
@export var invasor_a_partir_de: float = 40.0;
@export var invasor_ate: float = 120.0;

@export_category("Chefe")
#Chefes possíveis: em cada fase múltipla de "chefe_a_cada" um deles é sorteado
#(lista vazia = sem chefes)
@export var chefes: Array[PackedScene] = [preload("res://Enimes/rei_goblin.tscn"), preload("res://Enimes/xama_goblin.tscn")];
#Chefe sorteado para a fase atual
var chefe_scene: PackedScene = null;
#Nome dele, para o título do fim da fase (o chefe já foi embora)
var nome_do_chefe: String = "";
@export var chefe_a_cada: int = 5;
#Segundos desde o começo da fase até ele aparecer
@export var chefe_chega_em: float = 6.0;
#Quanto do limite normal de inimigos continua valendo durante a luta
@export_range(0, 100, 5, "suffix:%") var inimigos_com_chefe: int = 40;
#Sacos de sementes que o chefe deixa cair
@export var sementes_do_chefe: int = 3;
#Depois da vitória, segundos para recolher o prêmio antes da loja
@export var tempo_do_premio: float = 8.0;

#Se não achou lugar, tenta de novo depois deste tempo
const NOVA_TENTATIVA = 3.0;

var tempo_restante: float = 0.0;
#Quando o invasor desta fase aparece (INF = não aparece)
var momento_invasor: float = INF;
#Chefe desta fase; a fase só termina depois de ele cair
var chefe: Chefe = null;
var chefe_caiu: bool = false;
var momento_chefe: float = 0.0;
var player_inicio: Vector2;
#Lugares aonde dá para chegar andando (calculado uma vez, para sortear o baú)
var pontos_do_bau: Dictionary = {};
var ultimo_bau: Vector2 = Vector2.INF;

func _ready():
	add_to_group(GROUP);
	tempo_restante = duracao_da_fase(GameManager.fase_atual);
	sortear_invasor();
	preparar_chefe();
	var player = get_tree().current_scene.get_node_or_null("Player");
	if player: player_inicio = player.global_position;
	#A física só conhece as colisões do mapa depois dos primeiros quadros
	await get_tree().physics_frame;
	await get_tree().physics_frame;
	criar_bau();

#BAÚ DA FASE: um por fase, num lugar sorteado aonde o player consegue chegar
func criar_bau():
	if not is_inside_tree() or not bau_scene: return
	var mundo = get_tree().current_scene;
	if not mundo is Node2D: return
	var ponto = LocalDoBau.sortear(mundo, pontos_andaveis(), ultimo_bau);
	if ponto == Vector2.INF: return
	ultimo_bau = ponto;
	var bau = bau_scene.instantiate();
	bau.position = ponto;
	mundo.add_child(bau);
	get_tree().call_group("avisos", "avisar_bau");

func pontos_andaveis() -> Dictionary:
	if pontos_do_bau.is_empty():
		pontos_do_bau = LocalDoBau.pontos_alcancaveis(get_tree().current_scene, player_inicio);
	return pontos_do_bau;

#INVASOR: no começo da fase sorteia se ele vem e em que momento
func sortear_invasor():
	momento_invasor = INF;
	var fase = GameManager.fase_atual;
	if not invasor_scene or fase < fase_do_primeiro_invasor or eh_fase_de_boss(fase): return
	if randf() * 100.0 < chance_invasor:
		momento_invasor = randf_range(invasor_a_partir_de, invasor_ate);

func chamar_invasor():
	momento_invasor = INF;
	#No máximo um por vez, e nunca junto do chefe
	if eh_fase_de_boss(GameManager.fase_atual): return
	if get_tree().get_first_node_in_group(Chefe.GRUPO_CHEFES): return
	if not trazer(invasor_scene, "invader_alert"):
		momento_invasor = tempo_da_fase() + NOVA_TENTATIVA;

#Cria o invasor ou o chefe fora da tela, com som e aviso. null = não achou lugar
func trazer(cena: PackedScene, som: String) -> Chefe:
	var mundo = get_tree().current_scene;
	if not mundo is Node2D: return null
	var inimigo: Chefe = cena.instantiate();
	var ponto = inimigo.sortear_lugar(mundo, pontos_andaveis().keys());
	if ponto == Vector2.INF:
		inimigo.free();
		return null
	inimigo.position = ponto;
	mundo.add_child(inimigo);
	Sfx.play(som);
	get_tree().call_group("avisos", "avisar_chefe", inimigo);
	return inimigo;

#Ficou preso longe do player: reaparece perto, fora da tela
func aproximar_chefe(inimigo: Chefe):
	var ponto = inimigo.sortear_lugar(get_tree().current_scene, pontos_andaveis().keys());
	if ponto != Vector2.INF:
		inimigo.global_position = ponto;

#region CHEFE
#No começo de cada fase: menos inimigos comuns durante a luta
func preparar_chefe():
	chefe = null;
	chefe_caiu = false;
	if eh_fase_de_boss(GameManager.fase_atual):
		chefe_scene = chefes.pick_random();
	momento_chefe = chefe_chega_em;
	limitar_inimigos(inimigos_com_chefe if eh_fase_de_boss(GameManager.fase_atual) else 100);

func limitar_inimigos(porcentagem: int):
	var spawner = get_tree().get_first_node_in_group(MobSpawner.GROUP);
	if spawner: spawner.porcentagem_do_limite = porcentagem;

#A fase do chefe não termina pelo relógio: no zero, ele entra em fúria
func cuidar_do_chefe():
	tempo_restante = maxf(tempo_restante, 0.0);
	if chefe == null:
		if tempo_da_fase() >= momento_chefe:
			chefe = trazer(chefe_scene, "boss_alert");
			momento_chefe = tempo_da_fase() + NOVA_TENTATIVA;
	elif tempo_restante <= 0.0 and is_instance_valid(chefe):
		chefe.enfurecer();

#Avisado por todo inimigo grande que morre (o invasor não encerra a fase)
func chefe_derrotado(quem: Chefe):
	if quem != chefe or chefe_caiu: return
	chefe_caiu = true;
	nome_do_chefe = quem.nome.trim_suffix(" enfurecido");
	tempo_restante = tempo_do_premio;
	limitar_inimigos(0);
	expulsar_goblins(quem);
	soltar_sementes(quem.global_position);

func soltar_sementes(onde: Vector2):
	var mundo = get_tree().current_scene;
	if not mundo is Node2D: return
	for i in sementes_do_chefe:
		var lado = Vector2.from_angle(TAU * i / sementes_do_chefe + 0.4) * 70.0;
		Semente.soltar(mundo, onde, onde + lado);

#Sem o rei, os outros fogem: somem aos poucos, sem ferir e sem contar como abate
func expulsar_goblins(rei: Chefe):
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == rei or enemy.is_queued_for_deletion(): continue
		enemy.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED);
		#O goblin fica parado, mas o sumiço continua
		var tween = enemy.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS);
		tween.tween_property(enemy, "modulate:a", 0.0, 0.6);
		tween.tween_callback(enemy.queue_free);
	remover_dinamites();

func remover_dinamites():
	for node in get_tree().current_scene.get_children():
		var script = node.get_script();
		if script and script.resource_path.ends_with("dynamite.gd"):
			node.queue_free();
#endregion

#Segundos desde o começo da fase
func tempo_da_fase() -> float:
	return duracao_da_fase(GameManager.fase_atual) - tempo_restante;

func _process(delta):
	if GameManager.is_game_over or GameManager.na_loja: return
	tempo_restante -= delta;
	if eh_fase_de_boss(GameManager.fase_atual) and not chefe_caiu:
		cuidar_do_chefe();
		return
	if not chefe_caiu and tempo_da_fase() >= momento_invasor:
		chamar_invasor();
	if tempo_restante <= 0.0:
		terminar_fase();

#ATALHOS DE TESTE (só rodando pelo editor; não existem no executável exportado)
#N = termina a fase agora e abre a loja | G = +50 de ouro | V = chama o invasor
#B = termina a fase e deixa a próxima como fase de chefe
#(F9/F10 não: o editor usa essas teclas no depurador e congela o jogo)
func _unhandled_input(event):
	if not OS.is_debug_build(): return
	if not (event is InputEventKey and event.pressed and not event.echo): return
	match event.keycode:
		KEY_N:
			if not GameManager.na_loja and not GameManager.is_game_over:
				terminar_fase();
		KEY_V:
			if not GameManager.na_loja and not GameManager.is_game_over:
				chamar_invasor();
		KEY_B:
			if not GameManager.na_loja and not GameManager.is_game_over and chefe_a_cada > 0:
				GameManager.fase_atual = (GameManager.fase_atual / chefe_a_cada + 1) * chefe_a_cada - 1;
				terminar_fase();
		KEY_G:
			GameManager.gold_counter += 50;
			Sfx.play("gold_pickup");

func fator_vida(fase: int = GameManager.fase_atual) -> float:
	return 1.0 + (fase - 1) * vida_por_fase / 100.0;

func fator_dano(fase: int = GameManager.fase_atual) -> float:
	return 1.0 + (fase - 1) * dano_por_fase / 100.0;

func duracao_da_fase(fase: int) -> float:
	return duracao_fase_boss if eh_fase_de_boss(fase) else duracao_fase;

func eh_fase_de_boss(fase: int) -> bool:
	return not chefes.is_empty() and chefe_a_cada > 0 and fase % chefe_a_cada == 0;

#Texto do tempo que falta na fase, ex.: "02:13"
func tempo_restante_texto() -> String:
	var segundos = maxi(ceili(tempo_restante), 0);
	return "%02d:%02d" % [segundos / 60, segundos % 60];

#FIM DA FASE
func terminar_fase():
	tempo_restante = 0.0;
	#Primeiro recolhe o que ficou no chão: as sementes contam para a fase vencida
	limpar_mapa();
	Progresso.fase_concluida(GameManager.fase_atual);
	voltar_player_ao_inicio();
	perguntar_se_volta();

#Fim de fase: continuar (loja e próxima fase) ou voltar ao acampamento com tudo
func perguntar_se_volta():
	GameManager.na_loja = true;
	get_tree().paused = true;
	var escolha = EscolhaChefe.new();
	get_tree().current_scene.add_child(escolha);
	var titulo = "O %s caiu!" % nome_do_chefe if eh_fase_de_boss(GameManager.fase_atual) and chefe_caiu else "Fase %d vencida!" % GameManager.fase_atual;
	escolha.abrir(titulo, GameManager.fase_atual + 1, Progresso.sementes_da_expedicao);
	escolha.continuar.connect(abrir_loja);
	escolha.voltar.connect(voltar_ao_acampamento);

func voltar_ao_acampamento():
	var player = GameManager.player;
	if player and is_instance_valid(player):
		Progresso.voltar_vencendo(GameManager.fase_atual, GameManager.gold_counter,
			player.equipamentos.equipados, player.equipamentos.mochila);
	else:
		Progresso.voltar_vencendo(GameManager.fase_atual);
	get_tree().paused = false;
	GameManager.reset();
	get_tree().change_scene_to_file(Acampamento.CENA);

func limpar_mapa():
	var scene = get_tree().current_scene;
	#Inimigos (inclusive reparadores) somem sem contar como abate
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free();
	#Flechas no ar e chuva de flechas
	for projetil in get_tree().get_nodes_in_group("projeteis"):
		projetil.queue_free();
	recolher_equipamentos();
	remover_dinamites();
	for node in scene.get_children():
		#Sementes que ficaram no chão também são recolhidas
		if node is Semente and not node.is_queued_for_deletion():
			Progresso.pegar_semente(node.id);
			node.queue_free();
		#Ouro no chão (moedas e sacos) é recolhido automaticamente, pelo valor de cada um
		if "gold_amout" in node:
			GameManager.gold_counter += ouro_com_bonus(int(node.gold_amout));
			node.queue_free();

#O ouro recolhido também ganha o bônus do anel de esmeralda
func ouro_com_bonus(valor: int) -> int:
	var player = GameManager.player;
	if not player or not is_instance_valid(player): return valor
	return player.equipamentos.ouro_com_bonus(valor);

#O baú some com a fase. Item que ficou no chão é equipado ou vai para a mochila
func recolher_equipamentos():
	for bau in get_tree().get_nodes_in_group(Bau.GRUPO):
		bau.queue_free();
	var player = GameManager.player;
	for item in get_tree().get_nodes_in_group(EquipamentoItem.GRUPO):
		if player and is_instance_valid(player) and not item.is_queued_for_deletion():
			if player.equipamentos.equipado(Equipamentos.DEFINICOES[item.id].tipo) == "":
				player.equipamentos.equipar(item.id);
			else:
				player.equipamentos.guardar(item.id);
		item.queue_free();

func voltar_player_ao_inicio():
	var player = GameManager.player;
	if not player or not is_instance_valid(player): return
	player.global_position = player_inicio;
	player.velocity = Vector2.ZERO;

#LOJA (jogo pausado enquanto estiver aberta)
func abrir_loja():
	GameManager.na_loja = true;
	Sfx.play("ui_confirm");
	if shop_scene:
		var shop = shop_scene.instantiate();
		get_tree().current_scene.add_child(shop);
		shop.fechou.connect(comecar_proxima_fase);
		shop.abrir(GameManager.fase_atual, tempo_loja);
	get_tree().paused = true;

func comecar_proxima_fase():
	GameManager.fase_atual += 1;
	GameManager.na_loja = false;
	tempo_restante = duracao_da_fase(GameManager.fase_atual);
	get_tree().paused = false;
	sortear_invasor();
	preparar_chefe();
	#O clique no botão da loja não deve virar um ataque
	Input.action_release("attack_1");
	criar_bau();
