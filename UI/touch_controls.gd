extends CanvasLayer

#Controles de toque (versão celular):
# - joystick: toque e arraste em qualquer lugar da metade esquerda da tela
# - botão grande (espada ou arco): ataca (segurando, continua atacando;
#   o arqueiro arrastando o dedo mira)
# - botão pequeno: especial do personagem (mostra a recarga)
# - botão de cima: habilidade do personagem (mostra a recarga)
# - botão da bota: esquiva (mostra a recarga em volta)
# - ícone da mochila, ao lado dos equipamentos: abre a mochila
# - botão de pausa (e o botão "voltar" do Android)
#MIRA: arrastando o dedo a partir do botão, o arqueiro mira a flecha e a chuva
#de flechas, e o artificer mira o óleo; solta para atirar. Voltar o dedo para
#o botão antes de soltar cancela. Um toque sem arrastar usa o alvo automático.
#No acampamento só há joystick, esquiva, pausa e o botão de usar (a mesma ação da
#habilidade), no lugar do ataque.
#Eles acionam as mesmas ações do teclado (move_*, attack_1, sacred_spell,
#habilidade, dodge),
#então o player funciona igual no PC e no celular.

const STICK_RAIO = 80.0;
const STICK_ZONA_MORTA = 0.25;
const ATAQUE_RAIO = 72.0;
const RITUAL_RAIO = 50.0;
const ESQUIVA_RAIO = 44.0;
const HABILIDADE_RAIO = 46.0;
const PAUSA_TAMANHO = 52.0;
const REPETIR_ATAQUE = 0.12;
#Arrasto mínimo (a partir do centro do botão) para começar a mirar
const MIRA_ZONA_MORTA = 28.0;
#Arrasto que leva a área até o fim do alcance
const MIRA_ARRASTO_MAXIMO = 120.0;

#Ícones do personagem escolhido
var icone_ataque: Texture2D = load(Personagens.ficha(Settings.personagem).icone_ataque);
var icone_especial: Texture2D = load(Personagens.ficha(Settings.personagem).icone_especial);

var icone_habilidade: Texture2D = load(Personagens.ficha(Settings.personagem).icone_habilidade);

var icone_usar: Texture2D = preload("res://UI/icons/usar.png");
#No acampamento não há luta
var acampamento: bool = false;

var icone_esquiva: Texture2D = preload("res://Addons/Tiny Swords/UI/Icons Loja/speed.png");

var tela: Control;
#Toques em andamento: índice do dedo -> o que ele está fazendo
var dedo_stick := -1;
var dedo_ataque := -1;
var dedo_ritual := -1;
var dedo_esquiva := -1;
var dedo_habilidade := -1;
var stick_base := Vector2.ZERO;
var stick_ponta := Vector2.ZERO;
var tempo_ataque := 0.0;
#Mira arrastando: onde está o dedo e se já saiu do botão alguma vez
var ponta_ataque := Vector2.ZERO;
var ponta_area := Vector2.ZERO;
var mirando_ataque := false;
var mirando_area := false;

func _ready():
	#O player vê este grupo e mira pelo joystick em vez do mouse
	add_to_group("touch_controls");
	acampamento = get_tree().get_first_node_in_group("acampamento") != null;
	layer = 15;
	process_mode = Node.PROCESS_MODE_ALWAYS;
	#Roda antes do player no quadro, para ele ver o "apertou agora" do ataque repetido
	process_priority = -10;
	tela = Control.new();
	tela.set_anchors_preset(Control.PRESET_FULL_RECT);
	#Não bloqueia os cliques/toques dos menus
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE;
	tela.draw.connect(desenhar);
	add_child(tela);

func em_jogo() -> bool:
	return not get_tree().paused and not GameManager.is_game_over and GameManager.player != null;

func tamanho() -> Vector2:
	return tela.get_viewport_rect().size;

func centro_ataque() -> Vector2:
	var t = tamanho();
	return Vector2(t.x - 120, t.y - 115);

func centro_ritual() -> Vector2:
	return centro_ataque() + Vector2(-150, 35);

func centro_esquiva() -> Vector2:
	return centro_ataque() + Vector2(-105, -105);

func centro_habilidade() -> Vector2:
	if acampamento: return centro_ataque()
	return centro_ataque() + Vector2(18, -142);

#Os equipamentos da tela de jogo
func tocou_nos_equipamentos(pos: Vector2) -> bool:
	var slots = get_tree().get_first_node_in_group("equip_slots");
	return slots != null and slots.get_global_rect().grow(6).has_point(pos);

func retangulo_pausa() -> Rect2:
	#Ao lado do painel do ritual, no canto de cima
	return Rect2(Vector2(158, 14), Vector2(PAUSA_TAMANHO, PAUSA_TAMANHO));

func _process(delta):
	var ativo = em_jogo();
	if visible != ativo:
		visible = ativo;
		if not ativo: soltar_tudo();
	if not ativo: return
	#Segurando a espada: ataca de novo assim que o golpe anterior termina
	if dedo_ataque != -1:
		tempo_ataque -= delta;
		if tempo_ataque <= 0.0 and not mirando_ataque and not GameManager.player.is_attacking:
			apertar_ataque();
	tela.queue_redraw();

func _input(event):
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag): return
	if not visible: return
	var pos = event.position;
	if event is InputEventScreenTouch and event.pressed:
		if retangulo_pausa().grow(10).has_point(pos):
			pausar();
		elif tocou_nos_equipamentos(pos):
			soltar_tudo();
			get_tree().call_group(MochilaUi.GRUPO, "abrir");
		elif pos.distance_to(centro_esquiva()) <= ESQUIVA_RAIO + 12:
			dedo_esquiva = event.index;
			Input.action_press("dodge");
		elif pos.distance_to(centro_habilidade()) <= (ATAQUE_RAIO if acampamento else HABILIDADE_RAIO) + 12:
			dedo_habilidade = event.index;
			if mira_na_habilidade():
				comecar_mira_de_area(pos);
			else:
				Input.action_press("habilidade");
		elif not acampamento and pos.distance_to(centro_ataque()) <= ATAQUE_RAIO + 14:
			dedo_ataque = event.index;
			ponta_ataque = pos;
			mirando_ataque = false;
			apertar_ataque();
		elif not acampamento and pos.distance_to(centro_ritual()) <= RITUAL_RAIO + 14:
			dedo_ritual = event.index;
			if mira_no_especial():
				comecar_mira_de_area(pos);
			else:
				Input.action_press("sacred_spell");
		elif pos.x < tamanho().x * 0.5 and dedo_stick == -1:
			dedo_stick = event.index;
			stick_base = pos;
			stick_ponta = pos;
		else:
			return
		get_viewport().set_input_as_handled();
	elif event is InputEventScreenTouch:
		if event.index == dedo_stick:
			dedo_stick = -1;
			aplicar_direcao(Vector2.ZERO);
		elif event.index == dedo_ataque:
			dedo_ataque = -1;
			Input.action_release("attack_1");
			soltar_mira_de_ataque();
		elif event.index == dedo_ritual:
			dedo_ritual = -1;
			Input.action_release("sacred_spell");
			if mira_no_especial(): soltar_mira_de_area(true);
		elif event.index == dedo_esquiva:
			dedo_esquiva = -1;
			Input.action_release("dodge");
		elif event.index == dedo_habilidade:
			dedo_habilidade = -1;
			Input.action_release("habilidade");
			if mira_na_habilidade(): soltar_mira_de_area(false);
	elif event is InputEventScreenDrag and event.index == dedo_ataque:
		arrastar_mira_de_ataque(pos);
		get_viewport().set_input_as_handled();
	elif event is InputEventScreenDrag and ((event.index == dedo_ritual and mira_no_especial()) or (event.index == dedo_habilidade and mira_na_habilidade())):
		arrastar_mira_de_area(pos, centro_ritual() if event.index == dedo_ritual else centro_habilidade());
		get_viewport().set_input_as_handled();
	elif event is InputEventScreenDrag and event.index == dedo_stick:
		var deslocamento = (pos - stick_base).limit_length(STICK_RAIO);
		stick_ponta = stick_base + deslocamento;
		aplicar_direcao(deslocamento / STICK_RAIO);
		get_viewport().set_input_as_handled();

#region MIRA ARRASTANDO
func ataque_do_player() -> String:
	var player = GameManager.player;
	return player.personagem.get("ataque", "") if player else "";

func mira_no_ataque() -> bool:
	return ataque_do_player() == "arco";

func mira_no_especial() -> bool:
	return not acampamento and ataque_do_player() == "arco";

func mira_na_habilidade() -> bool:
	return not acampamento and ataque_do_player() == "adaga";

func arrastar_mira_de_ataque(pos: Vector2):
	ponta_ataque = pos;
	if not mira_no_ataque(): return
	var v = pos - centro_ataque();
	if v.length() > MIRA_ZONA_MORTA:
		mirando_ataque = true;
		GameManager.player.toque_mira_ataque = v.normalized();
	else:
		#De volta ao botão: cancela (soltar aqui não atira)
		GameManager.player.toque_mira_ataque = Vector2.ZERO;

func soltar_mira_de_ataque():
	var player = GameManager.player;
	if mirando_ataque and player and player.toque_mira_ataque != Vector2.ZERO:
		player.atirar_mirado();
	mirando_ataque = false;

func comecar_mira_de_area(pos: Vector2):
	ponta_area = pos;
	mirando_area = false;

func arrastar_mira_de_area(pos: Vector2, centro: Vector2):
	ponta_area = pos;
	var v = pos - centro;
	if v.length() > MIRA_ZONA_MORTA:
		mirando_area = true;
		GameManager.player.toque_mira_area = (v / MIRA_ARRASTO_MAXIMO).limit_length(1.0);
	else:
		GameManager.player.toque_mira_area = Vector2.ZERO;

#Sem arrastar: alvo automático. Arrastou e voltou ao botão: cancela
func soltar_mira_de_area(especial: bool):
	var player = GameManager.player;
	if player == null: return
	var cancelou = mirando_area and player.toque_mira_area == Vector2.ZERO;
	mirando_area = false;
	if cancelou: return
	if especial:
		player.lancar_especial_mirado();
	else:
		player.usar_habilidade_mirada();

func desenhar_dedo_mirando(centro: Vector2, ponta: Vector2):
	var v = ponta - centro;
	var cancela = v.length() <= MIRA_ZONA_MORTA;
	var cor = Color(1, 0.4, 0.3, 0.8) if cancela else Color(1, 0.95, 0.7, 0.85);
	if not cancela:
		tela.draw_line(centro, ponta, Color(cor, 0.5), 4.0, true);
	tela.draw_circle(ponta, 18.0, Color(cor, 0.35));
	tela.draw_arc(ponta, 18.0, 0, TAU, 24, cor, 3.0, true);
#endregion

func apertar_ataque():
	#Solta e aperta de novo para contar como um novo "apertou agora"
	Input.action_release("attack_1");
	Input.action_press("attack_1");
	tempo_ataque = REPETIR_ATAQUE;

#O joystick funciona em 8 direções, igual às teclas, para os ataques
#para cima/baixo continuarem saindo como no teclado
func aplicar_direcao(vetor: Vector2):
	var dir = Vector2.ZERO;
	if vetor.length() >= STICK_ZONA_MORTA:
		var angulo = snappedf(vetor.angle(), PI / 4.0);
		dir = Vector2.from_angle(angulo).round();
	acao("move_right", dir.x > 0);
	acao("move_left", dir.x < 0);
	acao("move_down", dir.y > 0);
	acao("move_up", dir.y < 0);

func acao(nome: String, apertada: bool):
	if apertada: Input.action_press(nome);
	else: Input.action_release(nome);

func soltar_tudo():
	dedo_stick = -1; dedo_ataque = -1; dedo_ritual = -1; dedo_esquiva = -1; dedo_habilidade = -1;
	mirando_ataque = false; mirando_area = false;
	if GameManager.player:
		GameManager.player.toque_mira_ataque = Vector2.ZERO;
		GameManager.player.toque_mira_area = Vector2.ZERO;
	aplicar_direcao(Vector2.ZERO);
	Input.action_release("attack_1");
	Input.action_release("sacred_spell");
	Input.action_release("dodge");
	Input.action_release("habilidade");

func pausar():
	soltar_tudo();
	var pause_menu = get_tree().get_first_node_in_group("pause_menu");
	if pause_menu: pause_menu.pause();

func desenhar():
	#Joystick: só aparece enquanto o dedo está na tela
	if dedo_stick != -1:
		tela.draw_circle(stick_base, STICK_RAIO, Color(1, 1, 1, 0.12));
		tela.draw_arc(stick_base, STICK_RAIO, 0, TAU, 48, Color(1, 1, 1, 0.45), 3.0, true);
		tela.draw_circle(stick_ponta, STICK_RAIO * 0.42, Color(1, 1, 1, 0.5));
	var player = GameManager.player;
	if acampamento:
		desenhar_recarga(centro_habilidade(), ATAQUE_RAIO, icone_usar, 0.0, 0.0, Color(0.6, 0.42, 0.12, 0.7));
	else:
		desenhar_luta(player);
	desenhar_esquiva(player);
	desenhar_pausa();

func desenhar_luta(player):
	#Botão de ataque
	var ca = centro_ataque();
	var cor_ataque = Color(0.75, 0.2, 0.15, 0.75) if dedo_ataque != -1 else Color(0.55, 0.12, 0.1, 0.55);
	tela.draw_circle(ca, ATAQUE_RAIO, cor_ataque);
	tela.draw_arc(ca, ATAQUE_RAIO, 0, TAU, 48, Color(1, 0.9, 0.75, 0.8), 3.0, true);
	desenhar_icone(icone_ataque, ca, ATAQUE_RAIO * 1.1);
	#Especial e habilidade, com a recarga em volta
	if player != null:
		desenhar_recarga(centro_ritual(), RITUAL_RAIO, icone_especial, player.ritual_cooldown, player.ritual_interval, Color(0.2, 0.35, 0.75, 0.7));
		desenhar_recarga(centro_habilidade(), HABILIDADE_RAIO, icone_habilidade, player.habilidade_cooldown, player.personagem.recarga_habilidade, Color(0.6, 0.42, 0.12, 0.7));
	#Dedo mirando: bolinha onde está o dedo, ligada ao botão
	if dedo_ataque != -1 and mirando_ataque:
		desenhar_dedo_mirando(ca, ponta_ataque);
	if mirando_area and dedo_ritual != -1 and mira_no_especial():
		desenhar_dedo_mirando(centro_ritual(), ponta_area);
	if mirando_area and dedo_habilidade != -1 and mira_na_habilidade():
		desenhar_dedo_mirando(centro_habilidade(), ponta_area);

func desenhar_esquiva(player):
	#Botão da esquiva com a recarga em volta
	var ce = centro_esquiva();
	tela.draw_circle(ce, ESQUIVA_RAIO, Color(0.15, 0.45, 0.35, 0.65));
	var recarregando = player != null and player.esquiva.espera > 0.0;
	var parte = 1.0 - player.esquiva.espera / player.esquiva.recarga_total() if recarregando else 1.0;
	tela.draw_arc(ce, ESQUIVA_RAIO, -PI / 2, -PI / 2 + TAU * parte, 48, Color(0.8, 1, 0.9, 0.9), 3.0, true);
	desenhar_icone(icone_esquiva, ce, ESQUIVA_RAIO * 1.1, Color(1, 1, 1, 0.4 if recarregando else 1.0));

func desenhar_pausa():
	#Botão de pausa
	var r = retangulo_pausa();
	tela.draw_rect(r, Color(0, 0, 0, 0.45));
	tela.draw_rect(r, Color(1, 1, 1, 0.7), false, 2.0);
	var barra = Vector2(8, r.size.y * 0.5);
	tela.draw_rect(Rect2(r.get_center() + Vector2(-13, -barra.y / 2), barra), Color(1, 1, 1, 0.9));
	tela.draw_rect(Rect2(r.get_center() + Vector2(5, -barra.y / 2), barra), Color(1, 1, 1, 0.9));

func desenhar_recarga(c: Vector2, raio: float, icone: Texture2D, espera: float, total: float, cor: Color):
	if espera <= 0.0 or total <= 0.0:
		tela.draw_circle(c, raio, cor);
		tela.draw_arc(c, raio, 0, TAU, 48, Color(1, 0.95, 0.6, 0.9), 3.0, true);
		desenhar_icone(icone, c, raio * 1.1);
		return
	tela.draw_circle(c, raio, Color(0.15, 0.15, 0.2, 0.55));
	var falta = clampf(espera / total, 0.0, 1.0);
	tela.draw_arc(c, raio - 3, -PI / 2, -PI / 2 + TAU * (1.0 - falta), 48, Color(0.55, 0.75, 1, 0.9), 5.0, true);
	desenhar_icone(icone, c, raio * 1.1, Color(1, 1, 1, 0.35));
	var fonte = ThemeDB.fallback_font;
	var texto = str(ceili(espera));
	tela.draw_string_outline(fonte, c + Vector2(-30, 9), texto, HORIZONTAL_ALIGNMENT_CENTER, 60, 26, 6, Color(0, 0, 0, 0.8));
	tela.draw_string(fonte, c + Vector2(-30, 9), texto, HORIZONTAL_ALIGNMENT_CENTER, 60, 26, Color(1, 1, 1));

func desenhar_icone(textura: Texture2D, centro: Vector2, lado: float, cor := Color(1, 1, 1, 1)):
	if textura == null: return
	var escala = lado / max(textura.get_width(), textura.get_height());
	var t = Vector2(textura.get_size()) * escala;
	tela.draw_texture_rect(textura, Rect2(centro - t / 2.0, t), false, cor);
