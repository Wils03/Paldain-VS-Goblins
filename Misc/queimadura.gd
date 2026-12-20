class_name Queimadura
extends Node2D

#FOGO num inimigo (arma flamejante, óleo) ou no player (golpes dos goblins):
#tira dano uma vez por segundo. Um novo golpe renova o tempo em vez de somar
#outra queimadura, e vale o fogo mais forte.

const NOME = "Queimadura";
const DURACAO = 3;
const TEXTURA = preload("res://Addons/Tiny Swords/Effects/Fire/Fire.png");
const QUADROS = 7;

var dano: int = 1;
var golpes_restantes: int = DURACAO;
var ate_o_proximo: float = 1.0;
var tempo: float = 0.0;

#A esquiva apaga o fogo do player
static func apagar(corpo: Node2D):
	var fogo = corpo.get_node_or_null(NOME);
	if fogo:
		fogo.name = "QueimaduraApagada";
		fogo.queue_free();

static func aplicar(enemy: Node2D, dano_por_segundo: float):
	if dano_por_segundo <= 0.0 or enemy.is_queued_for_deletion(): return
	var fogo = enemy.get_node_or_null(NOME);
	if not fogo:
		fogo = Queimadura.new();
		fogo.name = NOME;
		enemy.add_child(fogo);
	fogo.dano = maxi(roundi(dano_por_segundo), fogo.dano);
	fogo.golpes_restantes = DURACAO;

func _process(delta):
	tempo += delta;
	ate_o_proximo -= delta;
	queue_redraw();
	if ate_o_proximo > 0.0: return
	ate_o_proximo += 1.0;
	golpes_restantes -= 1;
	var enemy = get_parent();
	enemy.damage(dano);
	if enemy is Enemy and not enemy.is_queued_for_deletion():
		enemy.queimou.emit();
	if golpes_restantes <= 0:
		#Solta o nome: um golpe neste mesmo quadro cria um fogo novo
		name = "QueimaduraApagada";
		queue_free();

func _draw():
	var quadro = int(tempo * 12.0) % QUADROS;
	#O tamanho não depende da escala de cada inimigo
	var lado = 56.0 / maxf(absf(get_parent().scale.x), 0.01);
	draw_texture_rect_region(TEXTURA, Rect2(-lado / 2.0, -lado * 0.6, lado, lado),
		Rect2(quadro * 128, 0, 128, 128), Color(1, 1, 1, 0.85));
