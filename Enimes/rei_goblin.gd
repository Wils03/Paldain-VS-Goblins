class_name ReiGoblin
extends Chefe

#REI GOBLIN: chefe das fases múltiplas de 5 (quem chama é o PhaseManager).
#Golpe em área quando o player está perto, chuva de dinamites marcadas no chão
#e chamado de goblins. Com metade da vida fica mais rápido; se o tempo da fase
#acabar com ele vivo, entra em fúria.

@export_category("Ritmo")
#Segundos entre um ataque e outro
@export var espera_ataque: float = 2.4;
@export var tempo_cansado: float = 1.2;
#Com metade da vida: multiplica as esperas e a velocidade
@export var espera_ferido: float = 0.7;
@export var velocidade_ferido: float = 1.35;
#Na fúria (soma-se ao efeito de ferido)
@export var espera_furia: float = 0.6;
@export var velocidade_furia: float = 1.3;
@export var dano_furia: float = 1.5;

@export_category("Golpe em área")
@export var dano_golpe: int = 14;
@export var raio_golpe: float = 150.0;
#Duração do círculo no chão antes do golpe (dá para correr para fora)
@export var tempo_golpe: float = 1.1;

@export_category("Chuva de dinamites")
@export var dinamite_scene: PackedScene;
@export var dano_dinamite: int = 7;
@export var dinamites: int = 8;
@export var dinamites_ferido: int = 11;
@export var raio_da_chuva: float = 260.0;
@export var voo_dinamite: float = 1.25;
#Distância mínima entre as marcas: sempre sobra um vão para ficar
@export var vao: float = 115.0;

@export_category("Chamado")
@export var goblins: Array[PackedScene];
#Só chama de novo depois deste tempo e com poucos dos chamados ainda vivos
@export var espera_chamado: float = 18.0;
@export var maximo_para_chamar: int = 2;
@export var tempo_chamado: float = 0.9;

const ORIGEM_CHAMADO = "chefe";
const INTERVALO_DINAMITE = 0.13;
const TEMPO_LEVANTAR = 0.5;
const TEMPO_ONDA = 0.35;

#Centro da coroa em cada quadro, em pixels da folha, a partir do centro do quadro
const COROA = {
	&"Idle": [Vector2(0, -25), Vector2(0, -25), Vector2(1, -24), Vector2(1, -22), Vector2(1, -23), Vector2(2, -25), Vector2(0, -25)],
	&"Run": [Vector2(-2, -29), Vector2(-1, -29), Vector2(1, -22), Vector2(-2, -29), Vector2(-1, -29), Vector2(1, -22)],
	&"Atack_side_1": [Vector2(-6, -31), Vector2(-15, -32), Vector2(-16, -32), Vector2(12, -23), Vector2(17, -24), Vector2(10, -25)],
	&"Attack_down": [Vector2(-1, -32), Vector2(-7, -39), Vector2(-7, -39), Vector2(10, -25), Vector2(15, -24), Vector2(10, -27)],
	&"Attack_up": [Vector2(0, -29), Vector2(5, -34), Vector2(5, -34), Vector2(-9, -28), Vector2(-14, -28), Vector2(-4, -28)],
};
#De lado a cabeça é inclinada
const INCLINACAO = deg_to_rad(17.0);

enum Estado { PERSEGUIR, GOLPE, LANCAR, CHAMAR, CANSADO }
var estado: Estado = Estado.PERSEGUIR;
var ultimo_ataque: Estado = Estado.CHAMAR;
var restante: float = 0.0;
var espera: float = 1.5;
var ate_chamar: float = 6.0;
var ferido: bool = false;
var em_furia: bool = false;
var alvos: Array[Vector2] = [];
#Onda que se abre depois do golpe (0 = sem onda)
var onda: float = 0.0;

#Só fere por contato enquanto persegue: parado, é a hora de chegar perto e bater
@onready var dano_de_contato: int = attack_enemy;
@onready var coroa: Sprite2D = $AnimatedSprite2D/Coroa;

func _process(delta):
	super(delta);
	posicionar_coroa();
	if onda > 0.0:
		onda -= delta;
		queue_redraw();

func posicionar_coroa():
	var quadros: Array = COROA[sprite.animation];
	var lugar: Vector2 = quadros[sprite.frame % quadros.size()];
	var lado: float = -1.0 if sprite.flip_h else 1.0;
	coroa.position = lugar * Vector2(lado, 1.0);
	var de_frente: bool = sprite.animation in [&"Attack_down", &"Attack_up"];
	coroa.rotation = 0.0 if de_frente else INCLINACAO * lado;

func _physics_process(delta):
	if GameManager.is_game_over:
		parar();
		sprite.play("Idle");
		return
	restante -= delta;
	ate_chamar -= delta;
	match estado:
		Estado.PERSEGUIR: perseguir(delta);
		Estado.GOLPE: preparar_golpe();
		Estado.LANCAR: lancar();
		Estado.CHAMAR:
			if restante <= 0.0:
				chamar_goblins();
				cansar();
		Estado.CANSADO:
			if restante <= 0.0: voltar_a_perseguir();

func perseguir(delta: float):
	espera -= delta;
	if espera <= 0.0 and escolher_ataque(): return
	conferir_distancia(delta);

func escolher_ataque() -> bool:
	var distancia = ate_o_player().length();
	if distancia > LONGE: return false
	if ate_chamar <= 0.0 and contar_vivos(get_tree(), ORIGEM_CHAMADO) <= maximo_para_chamar:
		comecar(Estado.CHAMAR, tempo_chamado);
		Sfx.play("boss_call");
	#De perto quase sempre bate, mas não dá para decorar a ordem
	elif distancia <= raio_golpe and (ultimo_ataque != Estado.GOLPE or randf() < 0.5):
		comecar(Estado.GOLPE, tempo_golpe);
		Sfx.play("invader_charge");
	else:
		comecar(Estado.LANCAR, TEMPO_LEVANTAR);
		sortear_alvos();
	return true

func comecar(novo: Estado, duracao: float):
	estado = novo;
	ultimo_ataque = novo;
	restante = duracao;
	attack_enemy = 0;
	parar();
	sprite.flip_h = ate_o_player().x < 0.0;
	sprite.play("Idle" if novo == Estado.GOLPE else "Attack_up");

func cansar():
	estado = Estado.CANSADO;
	restante = tempo_cansado * fator_espera();
	sprite.position.x = sprite_x;
	queue_redraw();

func voltar_a_perseguir():
	estado = Estado.PERSEGUIR;
	attack_enemy = dano_de_contato;
	espera = espera_ataque * fator_espera();
	sprite.play("Run");
	perseguicao.set_physics_process(true);

func fator_espera() -> float:
	return (espera_ferido if ferido else 1.0) * (espera_furia if em_furia else 1.0);

#region GOLPE EM ÁREA
func preparar_golpe():
	#Treme enquanto toma impulso
	sprite.position.x = sprite_x + randf_range(-3.0, 3.0);
	queue_redraw();
	if restante > 0.0: return
	onda = TEMPO_ONDA;
	sprite.play("Attack_down", 1.5);
	sprite.frame = 3;
	Sfx.play("boss_slam");
	if ate_o_player().length() <= raio_golpe:
		ferir_player(dano_golpe);
	cansar();

func ferir_player(dano: int):
	var player = GameManager.player;
	if player and is_instance_valid(player):
		player.damage(roundi(dano * fator_dano));
		player.incendiar(fogo_no_golpe * fator_dano, chance_do_efeito);
#endregion

#region CHUVA DE DINAMITES
#A primeira e a do meio vão onde o player está; as outras, em volta dele
func sortear_alvos():
	alvos.clear();
	var total = dinamites_ferido if ferido else dinamites;
	var centro = GameManager.player_position;
	var tentativas = 0;
	while alvos.size() < total - 1 and tentativas < 200:
		tentativas += 1;
		var ponto = centro + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * raio_da_chuva;
		if ponto.distance_to(centro) < vao: continue
		if alvos.any(func(a): return a.distance_to(ponto) < vao): continue
		alvos.append(ponto);
	#INF = mira no player na hora em que a dinamite sai da mão
	alvos.insert(alvos.size() / 2, Vector2.INF);
	alvos.insert(0, Vector2.INF);

func lancar():
	if restante > 0.0: return
	if alvos.is_empty():
		cansar();
		return
	restante = INTERVALO_DINAMITE;
	var alvo = alvos.pop_front();
	if alvo == Vector2.INF: alvo = GameManager.player_position;
	var dinamite = dinamite_scene.instantiate();
	dinamite.start_position = position + Vector2(0, -90);
	dinamite.target_position = alvo;
	dinamite.flight_time = voo_dinamite;
	dinamite.arc_height = 190.0;
	dinamite.damage_amout = roundi(dano_dinamite * fator_dano);
	dinamite.fogo_no_player = fogo_no_golpe * fator_dano;
	get_parent().add_child(dinamite);
	Sfx.play("dynamite_fuse", -8.0);
#endregion

#region CHAMADO
func chamar_goblins():
	ate_chamar = espera_chamado;
	var solo = SpawnUtils.find_solo(get_tree());
	var inicio = randf() * TAU;
	for i in goblins.size():
		var goblin = goblins[i].instantiate();
		var ponto = lugar_do_goblin(goblin, inicio + TAU * i / goblins.size(), solo);
		if ponto == Vector2.INF:
			goblin.free();
			continue
		goblin.position = ponto;
		goblin.set_origem(ORIGEM_CHAMADO);
		get_parent().add_child(goblin);
		GoblinHouse.animar_saida(goblin, ponto);

#Em volta do rei, do lado sorteado ou no primeiro ao redor que couber
func lugar_do_goblin(goblin: Node2D, angulo: float, solo: TileMap) -> Vector2:
	for raio in [120.0, 80.0]:
		for k in 8:
			var ponto = global_position + Vector2.from_angle(angulo + TAU * k / 8.0) * raio;
			if SpawnUtils.ponto_valido(self, ponto, goblin, solo) and caminho_livre(ponto + PES):
				return ponto;
	return Vector2.INF;
#endregion

#region METADE DA VIDA E FÚRIA
func damage(amout: int):
	super(amout);
	if not ferido and health > 0.0 and health <= vida_maxima / 2.0:
		ferido = true;
		perseguicao.speed *= velocidade_ferido;
		Sfx.play("boss_call");

#O tempo da fase acabou e ele continua de pé
func enfurecer():
	if em_furia: return
	em_furia = true;
	nome += " enfurecido";
	fator_dano *= dano_furia;
	perseguicao.speed *= velocidade_furia;
	sprite.self_modulate = Color(1.0, 0.6, 0.55);
	Sfx.play("boss_call");
	get_tree().call_group("avisos", "avisar_furia", self);
#endregion

func _draw():
	draw_set_transform(PES);
	if estado == Estado.GOLPE:
		var cheio = clampf(1.0 - restante / tempo_golpe, 0.0, 1.0);
		draw_circle(Vector2.ZERO, raio_golpe, Color(1.0, 0.15, 0.1, 0.16));
		draw_circle(Vector2.ZERO, raio_golpe * cheio, Color(1.0, 0.15, 0.1, 0.22));
		draw_arc(Vector2.ZERO, raio_golpe, 0.0, TAU, 64, Color(1.0, 0.3, 0.15, 0.5 + 0.45 * cheio), 2.0 + 2.0 * cheio);
	if onda > 0.0:
		var abriu = 1.0 - onda / TEMPO_ONDA;
		draw_arc(Vector2.ZERO, raio_golpe * (0.3 + 0.7 * abriu), 0.0, TAU, 64, Color(1.0, 0.85, 0.5, 1.0 - abriu), 14.0 * (1.0 - abriu) + 2.0);
