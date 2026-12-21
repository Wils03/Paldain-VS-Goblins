class_name Invasor
extends Chefe

#INVASOR: goblin gigante que aparece em momentos aleatórios das fases (quem
#sorteia é o PhaseManager). Persegue como um goblin comum e, de tempos em
#tempos, marca uma faixa no chão e investe em linha reta: é a hora de esquivar.

@export_category("Investida")
@export var dano_investida: int = 20;
@export var velocidade_investida: float = 650.0;
@export var distancia_investida: float = 440.0;
#Só investe com o player a até esta distância
@export var alcance: float = 380.0;
#Segundos entre o fim de uma investida e a marca da próxima
@export var espera_investida: float = 4.0;
@export var largura_marca: float = 84.0;
#Duração da marca no chão; no fim dela a mira trava e dá para sair da frente
@export var tempo_marca: float = 0.8;
@export var tempo_mira_travada: float = 0.45;
#Parado depois da investida (chance de bater nele); maior se bateu numa parede
@export var tempo_cansado: float = 1.0;
@export var tempo_tonto: float = 1.8;

const INTERVALO_DO_RASTRO = 0.05;

enum Estado { PERSEGUIR, PREPARAR, INVESTIR, CANSADO }
var estado: Estado = Estado.PERSEGUIR;
var restante: float = 0.0;
var espera: float = 2.0;
var direcao: Vector2 = Vector2.RIGHT;
var percorrido: float = 0.0;
var acertou: bool = false;
var ate_o_rastro: float = 0.0;
@onready var mascara_normal: int = collision_mask;

func _physics_process(delta):
	if GameManager.is_game_over:
		parar();
		sprite.play("Idle");
		return
	restante -= delta;
	match estado:
		Estado.PERSEGUIR: perseguir(delta);
		Estado.PREPARAR: preparar();
		Estado.INVESTIR: investir(delta);
		Estado.CANSADO:
			if restante <= 0.0: voltar_a_perseguir();

func perseguir(delta: float):
	espera -= delta;
	var distancia = ate_o_player().length();
	if espera <= 0.0 and distancia <= alcance and caminho_livre(GameManager.player_position):
		comecar_marca();
		return
	conferir_distancia(delta);

func voltar_a_perseguir():
	estado = Estado.PERSEGUIR;
	espera = espera_investida;
	sprite.play("Run");
	perseguicao.set_physics_process(true);

#region INVESTIDA
func comecar_marca():
	estado = Estado.PREPARAR;
	restante = tempo_marca;
	parar();
	sprite.play("Idle");
	Sfx.play("invader_charge");
	mirar();

func mirar():
	var offset = ate_o_player();
	if offset.length() > 1.0:
		direcao = offset.normalized();
	sprite.flip_h = direcao.x < 0.0;

func preparar():
	if restante > tempo_mira_travada:
		mirar();
	#Treme enquanto toma impulso
	sprite.position.x = sprite_x + randf_range(-3.0, 3.0);
	if restante <= 0.0:
		estado = Estado.INVESTIR;
		sprite.position.x = sprite_x;
		percorrido = 0.0;
		acertou = false;
		ate_o_rastro = 0.0;
		#Passa por cima do player em vez de parar nele
		collision_mask = 1;
		sprite.play("Run", 2.5);
	queue_redraw();

func investir(delta: float):
	var antes = global_position;
	velocity = direcao * velocidade_investida;
	move_and_slide();
	var passo = global_position.distance_to(antes);
	percorrido += passo;
	acertar_player();
	ate_o_rastro -= delta;
	if ate_o_rastro <= 0.0:
		ate_o_rastro = INTERVALO_DO_RASTRO;
		deixar_rastro();
	if passo < velocidade_investida * delta * 0.25:
		Sfx.play("house_hit");
		cansar(tempo_tonto);
	elif percorrido >= distancia_investida:
		cansar(tempo_cansado);

func acertar_player():
	var player = GameManager.player;
	if acertou or not player or not is_instance_valid(player): return
	if not player.hitbox_area.overlaps_body(self): return
	#Uma chance por investida: quem rolou na hora certa escapou dela inteira
	acertou = true;
	player.damage(roundi(dano_investida * fator_dano));
	player.incendiar(fogo_no_golpe * fator_dano, chance_do_efeito);

func cansar(segundos: float):
	estado = Estado.CANSADO;
	restante = segundos;
	velocity = Vector2.ZERO;
	collision_mask = mascara_normal;
	sprite.play("Idle");
	queue_redraw();

func deixar_rastro():
	var copia = Sprite2D.new();
	copia.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame);
	copia.flip_h = sprite.flip_h;
	get_parent().add_child(copia);
	copia.global_transform = sprite.global_transform;
	copia.modulate = Color(1.0, 0.25, 0.2, 0.45);
	var tween = copia.create_tween();
	tween.tween_property(copia, "modulate:a", 0.0, 0.25);
	tween.tween_callback(copia.queue_free);

#Faixa vermelha no chão: enche até a hora da investida
func _draw():
	if estado != Estado.PREPARAR: return
	var origem = global_position + PES;
	var parede = raio_na_parede(origem + direcao * distancia_investida);
	var comprimento = distancia_investida if parede.is_empty() else origem.distance_to(parede.position);
	var meia = largura_marca / 2.0;
	var travada = restante <= tempo_mira_travada;
	var cheio = clampf(1.0 - restante / tempo_marca, 0.0, 1.0);
	draw_set_transform(PES, direcao.angle());
	draw_rect(Rect2(0, -meia, comprimento, largura_marca), Color(1.0, 0.15, 0.1, 0.16));
	draw_rect(Rect2(0, -meia, comprimento * cheio, largura_marca), Color(1.0, 0.15, 0.1, 0.22));
	draw_rect(Rect2(0, -meia, comprimento, largura_marca), Color(1.0, 0.3, 0.15, 0.95 if travada else 0.5), false, 4.0 if travada else 2.0);
	#Setas mostrando para onde ele vai
	var x = 50.0;
	while x < comprimento - 10.0:
		draw_polyline(PackedVector2Array([Vector2(x - 14, -20), Vector2(x + 6, 0), Vector2(x - 14, 20)]), Color(1.0, 0.55, 0.35, 0.75), 5.0);
		x += 60.0;
	draw_set_transform(Vector2.ZERO);
#endregion
