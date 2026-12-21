class_name Coelho
extends CharacterBody2D

#Coelho de enfeite nos cenários de neve e fazenda: fica parado, dá pulinhos,
#às vezes dorme e foge do jogador. Não bate nem apanha.
const FOLHA = preload("res://Cenarios/coelho.png");
const QUADRO = Vector2(51, 52);
const PARADO = 8;
const PULANDO = 5;
const RAIO_SUSTO = 110.0;
const RAPIDEZ = 55.0;
const RAPIDEZ_FUGA = 150.0;

enum Estado { PARADO, PULANDO, DORMINDO }

var estado = Estado.PARADO;
var tempo: float = 0.0;
var direcao: Vector2 = Vector2.ZERO;
var sprite: AnimatedSprite2D;

func _ready():
	add_to_group("coelhos");
	collision_layer = 0;
	collision_mask = 1 | 8 | 16;
	var forma = CollisionShape2D.new();
	forma.shape = CircleShape2D.new();
	forma.shape.radius = 6.0;
	add_child(forma);
	sprite = AnimatedSprite2D.new();
	sprite.sprite_frames = montar_quadros();
	sprite.offset = Vector2(0, -QUADRO.y / 2.0 + 3.0);
	add_child(sprite);
	parar(randf_range(0.5, 3.0));

func montar_quadros() -> SpriteFrames:
	var quadros = SpriteFrames.new();
	quadros.remove_animation("default");
	for d in [["parado", 0, PARADO, 6.0, true], ["pulando", PARADO, PULANDO, 12.0, true], ["dormindo", PARADO + PULANDO, 1, 1.0, false]]:
		quadros.add_animation(d[0]);
		quadros.set_animation_speed(d[0], d[3]);
		quadros.set_animation_loop(d[0], d[4]);
		for i in d[2]:
			var atlas = AtlasTexture.new();
			atlas.atlas = FOLHA;
			atlas.region = Rect2(Vector2((d[1] + i) * QUADRO.x, 0), QUADRO);
			quadros.add_frame(d[0], atlas);
	return quadros;

func parar(duracao: float):
	estado = Estado.PARADO;
	tempo = duracao;
	sprite.play("parado");

func pular(para: Vector2, duracao: float):
	estado = Estado.PULANDO;
	direcao = para.normalized();
	tempo = duracao;
	sprite.flip_h = direcao.x < 0;
	sprite.play("pulando");

func _physics_process(delta):
	var player = GameManager.player;
	var perto = player != null and is_instance_valid(player) and global_position.distance_to(player.global_position) < RAIO_SUSTO;
	if perto and estado != Estado.PULANDO:
		pular(global_position - player.global_position, 0.8);
	tempo -= delta;
	match estado:
		Estado.PULANDO:
			velocity = direcao * (RAPIDEZ_FUGA if perto else RAPIDEZ);
			if move_and_slide() and get_slide_collision_count() > 0:
				direcao = direcao.bounce(get_slide_collision(0).get_normal());
				sprite.flip_h = direcao.x < 0;
			if tempo <= 0: parar(randf_range(1.0, 4.0));
		Estado.PARADO, Estado.DORMINDO:
			if tempo > 0: return
			if randf() < 0.2:
				estado = Estado.DORMINDO;
				tempo = randf_range(4.0, 8.0);
				sprite.play("dormindo");
			else:
				pular(Vector2.from_angle(randf() * TAU), randf_range(0.5, 1.2));
