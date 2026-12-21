extends Node

#DASH: de tempos em tempos, perto do player e com o caminho livre, o inimigo
#para, recua a lança (tremendo, com uma faixa azul no chão mostrando para onde
#vai) e dispara em linha reta. Acerta uma vez por dash; quem esquivar escapa.
#Enquanto prepara e corre, o "Follow Player" fica desligado.

@export var alcance_minimo: float = 70.0;
@export var alcance_maximo: float = 240.0;
@export var velocidade: float = 560.0;
@export var distancia: float = 230.0;
#Dano do dash = attack_enemy * este fator (o encostar normal continua igual)
@export var fator_dano_dash: float = 2.0;
@export var tempo_preparo: float = 0.45;
@export var tempo_pausa: float = 0.4;
#Segundos entre um dash e o próximo (sorteado entre os dois)
@export var espera_minima: float = 3.0;
@export var espera_maxima: float = 5.0;
@export var cor: Color = Color(0.55, 0.85, 1.0);
#Quadro do ataque que mostra a lança recuada (preparo) e a estocada (dash)
@export var quadro_preparo: int = 2;
@export var quadro_dash: int = 3;

#Centro da colisão (os pés) em relação à posição do inimigo
const PES = Vector2(0, 17);
const INTERVALO_DO_RASTRO = 0.04;

enum Estado { ESPERAR, PREPARAR, DASH, PAUSA }
var estado: Estado = Estado.ESPERAR;
var restante: float = 0.0;
var espera: float = 0.0;
var direcao: Vector2 = Vector2.RIGHT;
var percorrido: float = 0.0;
var acertou: bool = false;
var ate_o_rastro: float = 0.0;

var enemy: Enemy;
var sprite: AnimatedSprite2D;
var perseguir: Node;
var marca: Line2D;
var sprite_x: float;

func _ready():
	enemy = get_parent();
	sprite = enemy.get_node("AnimatedSprite2D");
	perseguir = enemy.get_node_or_null("Follow Player");
	sprite_x = sprite.position.x;
	espera = randf_range(espera_minima, espera_maxima) * 0.6;
	marca = Line2D.new();
	marca.width = 18.0;
	marca.default_color = Color(cor, 0.0);
	marca.begin_cap_mode = Line2D.LINE_CAP_ROUND;
	marca.end_cap_mode = Line2D.LINE_CAP_ROUND;
	marca.z_index = -1;
	marca.visible = false;
	enemy.add_child.call_deferred(marca);

func _physics_process(delta):
	if GameManager.is_game_over:
		if estado != Estado.ESPERAR: voltar();
		return
	restante -= delta;
	match estado:
		Estado.ESPERAR: esperar(delta);
		Estado.PREPARAR: preparar();
		Estado.DASH: correr(delta);
		Estado.PAUSA:
			if restante <= 0.0: voltar();

func ate_o_player() -> Vector2:
	return GameManager.player_position - (enemy.global_position + PES);

func esperar(delta: float):
	espera -= delta;
	if espera > 0.0: return
	var player = GameManager.player;
	if not player or not is_instance_valid(player): return
	var distancia_player = ate_o_player().length();
	if distancia_player < alcance_minimo or distancia_player > alcance_maximo: return
	if player.hitbox_area.overlaps_body(enemy): return
	if not caminho_livre(GameManager.player_position): return
	comecar();

func caminho_livre(ate: Vector2) -> bool:
	var consulta = PhysicsRayQueryParameters2D.create(enemy.global_position + PES, ate, 1);
	return enemy.get_world_2d().direct_space_state.intersect_ray(consulta).is_empty();

func comecar():
	estado = Estado.PREPARAR;
	restante = tempo_preparo;
	if perseguir: perseguir.set_physics_process(false);
	enemy.velocity = Vector2.ZERO;
	direcao = ate_o_player().normalized();
	sprite.flip_h = direcao.x < 0.0;
	sprite.play("Attack");
	sprite.pause();
	sprite.frame = quadro_preparo;
	marca.visible = true;
	marca.points = PackedVector2Array([PES, PES + direcao * distancia]);

func preparar():
	var cheio = clampf(1.0 - restante / tempo_preparo, 0.0, 1.0);
	marca.default_color = Color(cor, 0.15 + 0.3 * cheio);
	#Treme enquanto toma impulso
	sprite.position.x = sprite_x + randf_range(-2.0, 2.0);
	if restante > 0.0: return
	sprite.position.x = sprite_x;
	marca.visible = false;
	estado = Estado.DASH;
	percorrido = 0.0;
	acertou = false;
	ate_o_rastro = 0.0;
	sprite.frame = quadro_dash;
	Sfx.play("dodge");

func correr(delta: float):
	var antes = enemy.global_position;
	enemy.velocity = direcao * velocidade;
	enemy.move_and_slide();
	var passo = enemy.global_position.distance_to(antes);
	percorrido += passo;
	ate_o_rastro -= delta;
	if ate_o_rastro <= 0.0:
		ate_o_rastro = INTERVALO_DO_RASTRO;
		deixar_rastro();
	if acertar_player() or passo < velocidade * delta * 0.25 or percorrido >= distancia:
		estado = Estado.PAUSA;
		restante = tempo_pausa;
		enemy.velocity = Vector2.ZERO;
		sprite.frame = quadro_dash + 1;

#Uma chance por dash: quem rolou na hora certa escapou dele inteiro
func acertar_player() -> bool:
	var player = GameManager.player;
	if acertou or not player or not is_instance_valid(player): return false
	if not player.hitbox_area.overlaps_body(enemy): return false
	acertou = true;
	player.damage(roundi(enemy.attack_enemy * fator_dano_dash * enemy.fator_dano));
	player.congelar(enemy.gelo_no_golpe, enemy.chance_do_efeito);
	return true

func deixar_rastro():
	var copia = Sprite2D.new();
	copia.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame);
	copia.flip_h = sprite.flip_h;
	enemy.get_parent().add_child(copia);
	copia.global_transform = sprite.global_transform;
	copia.modulate = Color(cor, 0.5);
	var tween = copia.create_tween();
	tween.tween_property(copia, "modulate:a", 0.0, 0.22);
	tween.tween_callback(copia.queue_free);

func voltar():
	estado = Estado.ESPERAR;
	espera = randf_range(espera_minima, espera_maxima);
	marca.visible = false;
	sprite.position.x = sprite_x;
	sprite.play();
	if perseguir: perseguir.set_physics_process(true);
