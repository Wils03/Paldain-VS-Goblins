class_name XamaGoblin
extends Chefe

#XAMÃ GOBLIN: chefe que luta de longe (o PhaseManager sorteia o chefe de cada
#fase de chefe). Mantém distância, lança bolas de fogo, acende círculos de fogo
#no chão e chama goblins. Quando o player chega perto, some numa nuvem e
#reaparece longe. Com metade da vida fica mais rápido; no fim do tempo, fúria.

@export_category("Distância")
#Fica entre estas distâncias do player
@export var distancia_minima: float = 250.0;
@export var distancia_maxima: float = 430.0;
#Player mais perto que isto: some e reaparece longe
@export var raio_fuga: float = 150.0;
@export var espera_fuga: float = 6.0;

@export_category("Ritmo")
@export var espera_ataque: float = 2.0;
@export var tempo_cansado: float = 0.9;
@export var espera_ferido: float = 0.7;
@export var velocidade_ferido: float = 1.3;
@export var espera_furia: float = 0.6;
@export var velocidade_furia: float = 1.3;
@export var dano_furia: float = 1.5;

@export_category("Bolas de fogo")
@export var dano_bola: int = 6;
@export var bolas: int = 3;
@export var bolas_ferido: int = 5;
#Abertura do leque de bolas, em graus
@export var leque: float = 36.0;
@export var rapidez_bola: float = 250.0;

@export_category("Círculos de fogo")
@export var dano_circulo: int = 4;
@export var circulos: int = 3;
@export var circulos_ferido: int = 5;
@export var raio_circulo: float = 70.0;

@export_category("Chamado")
@export var goblins: Array[PackedScene];
@export var espera_chamado: float = 16.0;
@export var maximo_para_chamar: int = 2;

const ORIGEM_CHAMADO = "chefe";
const TEMPO_CONJURAR = 0.7;
const TEMPO_SUMIR = 0.35;
const INTERVALO_BOLA = 0.12;

enum Estado { ANDAR, BOLAS, CIRCULOS, CHAMAR, SUMIR, APARECER, CANSADO }
var estado: Estado = Estado.ANDAR;
var ultimo_ataque: Estado = Estado.CHAMAR;
var restante: float = 0.0;
var espera: float = 1.5;
var ate_chamar: float = 4.0;
var ate_fugir: float = 0.0;
var bolas_a_lancar: int = 0;
var ferido: bool = false;
var em_furia: bool = false;

@onready var dano_de_contato: int = attack_enemy;
@onready var rapidez: float = perseguicao.speed;

func _physics_process(delta):
	if GameManager.is_game_over:
		parar();
		sprite.play("Idle");
		return
	restante -= delta;
	ate_chamar -= delta;
	ate_fugir -= delta;
	match estado:
		Estado.ANDAR: andar(delta);
		Estado.BOLAS: lancar_bolas();
		Estado.CIRCULOS:
			if restante <= 0.0:
				acender_circulos();
				cansar();
		Estado.CHAMAR:
			if restante <= 0.0:
				chamar_goblins();
				cansar();
		Estado.SUMIR:
			modulate.a = clampf(restante / TEMPO_SUMIR, 0.0, 1.0);
			if restante <= 0.0: reaparecer();
		Estado.APARECER:
			modulate.a = clampf(1.0 - restante / TEMPO_SUMIR, 0.0, 1.0);
			if restante <= 0.0:
				modulate.a = 1.0;
				cansar();
		Estado.CANSADO:
			if restante <= 0.0: voltar_a_andar();
	queue_redraw();

#region ANDAR (sempre de longe)
func andar(delta: float):
	var ate = ate_o_player();
	var distancia = ate.length();
	if distancia < raio_fuga and ate_fugir <= 0.0:
		sumir();
		return
	espera -= delta;
	if espera <= 0.0 and distancia <= LONGE and escolher_ataque(): return
	if distancia > distancia_maxima:
		perseguicao.set_physics_process(true);
		conferir_distancia(delta);
	else:
		perseguicao.set_physics_process(false);
		sprite.flip_h = ate.x < 0.0;
		if distancia < distancia_minima:
			#Recua do player
			move_with_detour(-ate.normalized() * velocidade_atual(perseguicao.speed, delta) * 100.0, delta);
			sprite.play("Run");
		else:
			velocity = Vector2.ZERO;
			sprite.play("Idle");

func escolher_ataque() -> bool:
	if ate_chamar <= 0.0 and contar_vivos(get_tree(), ORIGEM_CHAMADO) <= maximo_para_chamar:
		comecar(Estado.CHAMAR, TEMPO_CONJURAR);
		Sfx.play("boss_call");
	elif ultimo_ataque != Estado.CIRCULOS and randf() < 0.45:
		comecar(Estado.CIRCULOS, TEMPO_CONJURAR);
		Sfx.play("invader_charge");
	else:
		comecar(Estado.BOLAS, TEMPO_CONJURAR);
		bolas_a_lancar = bolas_ferido if ferido else bolas;
	return true

func comecar(novo: Estado, duracao: float):
	estado = novo;
	ultimo_ataque = novo;
	restante = duracao;
	attack_enemy = 0;
	parar();
	sprite.flip_h = ate_o_player().x < 0.0;
	sprite.play("Attack_up");

func cansar():
	estado = Estado.CANSADO;
	restante = tempo_cansado * fator_espera();
	sprite.play("Idle");

func voltar_a_andar():
	estado = Estado.ANDAR;
	attack_enemy = dano_de_contato;
	espera = espera_ataque * fator_espera();

func fator_espera() -> float:
	return (espera_ferido if ferido else 1.0) * (espera_furia if em_furia else 1.0);
#endregion

#region SUMIR E REAPARECER
func sumir():
	estado = Estado.SUMIR;
	restante = TEMPO_SUMIR;
	ate_fugir = espera_fuga * fator_espera();
	attack_enemy = 0;
	parar();
	Sfx.play("smoke_bomb", -4.0);

func reaparecer():
	var ponto = lugar_longe();
	if ponto != Vector2.INF:
		global_position = ponto;
	estado = Estado.APARECER;
	restante = TEMPO_SUMIR;

#Um lugar a uns 350 px do player, sem parede no caminho
func lugar_longe() -> Vector2:
	var solo = SpawnUtils.find_solo(get_tree());
	var alvo = GameManager.player_position;
	var inicio = randf() * TAU;
	for raio in [360.0, 300.0, 240.0]:
		for k in 12:
			var ponto = alvo + Vector2.from_angle(inicio + TAU * k / 12.0) * raio;
			if not SpawnUtils.ponto_valido(self, ponto, self, solo): continue
			var consulta = PhysicsRayQueryParameters2D.create(ponto + PES, alvo, 1);
			if get_world_2d().direct_space_state.intersect_ray(consulta).is_empty():
				return ponto;
	return Vector2.INF;
#endregion

#region FOGO
func lancar_bolas():
	if restante > 0.0: return
	if bolas_a_lancar <= 0:
		cansar();
		return
	var total = bolas_ferido if ferido else bolas;
	var i = total - bolas_a_lancar;
	bolas_a_lancar -= 1;
	restante = INTERVALO_BOLA;
	var de = global_position + PES;
	var alvo = GameManager.player_position;
	var desvio = 0.0 if total <= 1 else deg_to_rad(leque) * (float(i) / (total - 1) - 0.5);
	var para = de + (alvo - de).rotated(desvio);
	BolaDeFogo.lancar(get_parent(), de, para, rapidez_bola, roundi(dano_bola * fator_dano), fogo_no_golpe * fator_dano);
	Sfx.play("oil_ignite", -8.0);

#Um embaixo do player e os outros em volta dele
func acender_circulos():
	var total = circulos_ferido if ferido else circulos;
	var centro = GameManager.player_position;
	var mundo = get_parent();
	CirculoDeFogo.acender(mundo, centro, raio_circulo, roundi(dano_circulo * fator_dano), fogo_no_golpe * fator_dano);
	var inicio = randf() * TAU;
	for i in total - 1:
		var lado = Vector2.from_angle(inicio + TAU * i / (total - 1)) * raio_circulo * 2.2;
		CirculoDeFogo.acender(mundo, centro + lado, raio_circulo, roundi(dano_circulo * fator_dano), fogo_no_golpe * fator_dano);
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

func lugar_do_goblin(goblin: Node2D, angulo: float, solo: TileMap) -> Vector2:
	for raio in [110.0, 75.0]:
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
	#Brilho nas mãos enquanto conjura
	if estado in [Estado.BOLAS, Estado.CIRCULOS, Estado.CHAMAR] and restante > 0.0:
		var cor = Color(0.6, 1.0, 0.4, 0.55) if estado == Estado.CHAMAR else Color(1.0, 0.5, 0.1, 0.55);
		var t = 1.0 + 0.2 * sin(tempo * 25.0);
		draw_circle(Vector2(0, -75), 16.0 * t, cor);
		draw_circle(Vector2(0, -75), 8.0 * t, Color(1, 1, 0.8, 0.8));
