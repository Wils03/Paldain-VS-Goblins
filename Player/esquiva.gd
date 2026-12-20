class_name Esquiva
extends Node2D

#ESQUIVA do player (nó "Esquiva" dentro do Player): rola na direção em que está
#andando. Durante a rolagem nenhum dano acerta. A barra clara embaixo da vida
#mostra a recarga.

@export var duracao: float = 0.28;
@export var velocidade: float = 700.0;
#Segundos entre uma esquiva e outra (multiplicado pela ficha do personagem)
@export var recarga: float = 1.2;

@export_category("Visual (coordenadas locais do Player)")
@export var barra: Rect2 = Rect2(-66, 52, 132, 8);
const INTERVALO_DO_RASTRO = 0.05;

var direcao: Vector2 = Vector2.RIGHT;
var tempo_restante: float = 0.0;
var espera: float = 0.0;
var ate_o_rastro: float = 0.0;

@onready var player: Player = get_parent();
@onready var sprite: Sprite2D = player.get_node("Sprite2D");

func ativa() -> bool:
	return tempo_restante > 0.0;

func recarga_total() -> float:
	return recarga * player.personagem.recarga_esquiva;

func comecar():
	if ativa() or espera > 0.0: return
	direcao = player.ultima_direcao.normalized();
	tempo_restante = duracao;
	espera = recarga_total();
	ate_o_rastro = 0.0;
	#Interrompe o ataque que estava no meio
	player.is_attacking = false;
	player.attack_cooldown = 0.0;
	sprite.rotation = 0.0;
	player.animation_player.play(animacao_da_rolagem());
	if absf(direcao.x) > 0.1:
		sprite.flip_h = direcao.x < 0;
	Sfx.play("dodge");

#Quem tem cambalhota desenhada rola de costas para cima e de frente para baixo
func rolagem_propria() -> bool:
	return player.personagem.get("rolagem_propria", false);

func animacao_da_rolagem() -> String:
	if not rolagem_propria(): return "Run"
	if absf(direcao.y) > absf(direcao.x):
		return "Dodge_up" if direcao.y < 0.0 else "Dodge_down";
	return "Dodge_side";

func _physics_process(delta):
	if not ativa():
		if espera > 0.0:
			espera -= delta;
			queue_redraw();
		return
	tempo_restante -= delta;
	ate_o_rastro -= delta;
	if ate_o_rastro <= 0.0:
		ate_o_rastro = INTERVALO_DO_RASTRO;
		deixar_rastro();
	if ativa():
		if not rolagem_propria():
			sprite.rotation = TAU * (1.0 - tempo_restante / duracao) * (-1.0 if sprite.flip_h else 1.0);
	else:
		terminar();
	queue_redraw();

func terminar():
	tempo_restante = 0.0;
	sprite.rotation = 0.0;
	#Sai da rolagem no passo normal, sem escorregar
	player.velocity = direcao * player.speed * 100.0;
	player.animation_player.play("Run" if player.is_running else "Idle");

#Cópia transparente do personagem que some logo em seguida
func deixar_rastro():
	var copia: Sprite2D = sprite.duplicate(0);
	player.get_parent().add_child(copia);
	copia.global_transform = sprite.global_transform;
	copia.modulate = Color(0.75, 0.9, 1.0, 0.45);
	var tween = copia.create_tween();
	tween.tween_property(copia, "modulate:a", 0.0, 0.22);
	tween.tween_callback(copia.queue_free);

func _draw():
	if espera <= 0.0: return
	draw_rect(barra, Color(0.1, 0.1, 0.15, 0.6));
	var cheia = Rect2(barra.position, Vector2(barra.size.x * (1.0 - espera / recarga_total()), barra.size.y));
	draw_rect(cheia, Color(0.85, 0.95, 1.0, 0.9));
