extends Control

#BARRA DE VIDA GRANDE no topo da tela, para inimigos do grupo "chefes"
#(o invasor e, no futuro, os chefes). Aparece e some sozinha.

const TAMANHO = Vector2(360, 22);
const COR = Color(0.82, 0.13, 0.1);

#Vida desenhada: desce aos poucos até a vida real
var mostrada: float = 1.0;
var atual: Node = null;

func _process(delta):
	var chefe = get_tree().get_first_node_in_group(Invasor.GRUPO_CHEFES);
	if chefe != atual:
		atual = chefe;
		mostrada = 1.0;
	if chefe:
		mostrada = move_toward(mostrada, chefe.health / chefe.vida_maxima, delta * 0.4);
	queue_redraw();

func _draw():
	if not is_instance_valid(atual) or atual.is_queued_for_deletion(): return
	var caixa = Rect2(Vector2((size.x - TAMANHO.x) / 2.0, 0), TAMANHO);
	draw_rect(caixa.grow(3), Color(0.93, 0.7, 0.16));
	draw_rect(caixa.grow(1), Color(0.18, 0.118, 0.07));
	var real = clampf(atual.health / atual.vida_maxima, 0.0, 1.0);
	draw_rect(Rect2(caixa.position, Vector2(TAMANHO.x * mostrada, TAMANHO.y)), Color(1.0, 0.8, 0.45));
	draw_rect(Rect2(caixa.position, Vector2(TAMANHO.x * real, TAMANHO.y)), COR);
	var fonte = get_theme_default_font();
	var base = caixa.position + Vector2(0, 17);
	draw_string_outline(fonte, base, atual.nome, HORIZONTAL_ALIGNMENT_CENTER, TAMANHO.x, 16, 5, Color(0.15, 0.05, 0.03));
	draw_string(fonte, base, atual.nome, HORIZONTAL_ALIGNMENT_CENTER, TAMANHO.x, 16, Color.WHITE);
