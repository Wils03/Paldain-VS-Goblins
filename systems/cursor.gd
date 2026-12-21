extends Node

#CURSOR DO MOUSE (autoload "Cursor"; no celular só aparece com mouse): no lugar da seta do
#sistema, que some no meio da luta, usa os ponteiros do Tiny Swords:
# - seta nos menus, no acampamento, na pausa, na loja e no game over
# - quadro de mira durante a luta, com um ponto no meio

const SETA = preload("res://Addons/Tiny Swords/UI/Pointers/01.png");
const MIRA = preload("res://Addons/Tiny Swords/UI/Pointers/02.png");
#Ponta da seta no desenho de 64 px
const PONTA_SETA = Vector2(23, 18);
#A mira fica um pouco menor que o desenho original
const LADO_MIRA = 44;
const COR_PONTO = Color(0.96, 0.9, 0.72);
const COR_CONTORNO = Color(0.12, 0.12, 0.18);
const CENA_LUTA = "res://main.tscn";

enum Tipo { NENHUM, SETA, MIRA }

var atual: Tipo = Tipo.NENHUM;
var imagem_mira: Image;

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS;
	imagem_mira = montar_mira();

func montar_mira() -> Image:
	var im: Image = MIRA.get_image();
	im.decompress();
	im.convert(Image.FORMAT_RGBA8);
	im.resize(LADO_MIRA, LADO_MIRA, Image.INTERPOLATE_NEAREST);
	#Ponto no meio (com contorno) para saber o lugar exato
	var c = LADO_MIRA / 2;
	for y in range(c - 3, c + 3):
		for x in range(c - 3, c + 3):
			im.set_pixel(x, y, COR_CONTORNO);
	for y in range(c - 2, c + 2):
		for x in range(c - 2, c + 2):
			im.set_pixel(x, y, COR_PONTO);
	return im;

func _process(_delta):
	var tipo = Tipo.MIRA if em_luta() else Tipo.SETA;
	if tipo == atual: return
	atual = tipo;
	if tipo == Tipo.MIRA:
		Input.set_custom_mouse_cursor(imagem_mira, Input.CURSOR_ARROW, Vector2(LADO_MIRA, LADO_MIRA) / 2.0);
	else:
		Input.set_custom_mouse_cursor(SETA, Input.CURSOR_ARROW, PONTA_SETA);

func em_luta() -> bool:
	var cena = get_tree().current_scene;
	return cena != null and cena.scene_file_path == CENA_LUTA and not get_tree().paused and not GameManager.is_game_over;
