class_name Flecha
extends Area2D

#FLECHA do arqueiro: voa reto, acerta o primeiro inimigo (ou casa) e some.
#Passa por cima de árvores, pedras e água.

@export var velocidade: float = 620.0;
@export var alcance: float = 360.0;

var direcao: Vector2 = Vector2.RIGHT;
var dano: float = 10.0;
#Equipamentos de quem atirou: o arco de fogo, de gelo ou do trovão passa o efeito
var arma: Equipamentos;
var percorrido: float = 0.0;
var acertou: bool = false;

func _ready():
	#Removida pelo PhaseManager no fim da fase
	add_to_group("projeteis");
	$Sprite2D.rotation = direcao.angle();
	if arma:
		$Sprite2D.self_modulate = arma.cor_da_arma();
	body_entered.connect(on_body_entered);
	area_entered.connect(on_area_entered);

func _physics_process(delta):
	var passo = velocidade * delta;
	position += direcao * passo;
	percorrido += passo;
	#Some aos poucos no fim do alcance
	modulate.a = clampf((alcance - percorrido) / 60.0, 0.0, 1.0);
	if percorrido >= alcance:
		queue_free();

#Inimigos altos (o invasor) têm uma área do tamanho do corpo: acerta no peito também
func on_area_entered(area: Area2D):
	if area.is_in_group("corpo_inimigo"):
		on_body_entered(area.get_parent());

func on_body_entered(body: Node2D):
	if acertou or body.is_queued_for_deletion(): return
	if not (body.is_in_group("enemies") or body.is_in_group("estruturas")): return
	acertou = true;
	#Adiado: se o inimigo morrer, os itens dele não podem nascer no meio do passo de física
	acertar.call_deferred(body);

func acertar(body):
	if is_instance_valid(body):
		#Dano entre 70% e 100%: um tiro certeiro nunca sai com dano zero
		var valor = maxi(roundi(dano * randf_range(0.7, 1.0)), 1);
		if body.is_in_group("enemies"):
			body.damage(valor);
			if arma and is_instance_valid(arma):
				arma.efeitos_da_arma(body);
			Sfx.play("sword_hit", -5.0);
		else:
			#Casas dos goblins (o corpo de colisão é filho da casa)
			body.owner.damage(valor);
	queue_free();
