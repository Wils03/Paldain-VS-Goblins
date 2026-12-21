class_name MochilaUi
extends CanvasLayer

#MOCHILA DE EQUIPAMENTOS. O jogo fica pausado enquanto ela está aberta.
# - Tecla I ou toque no ícone da mochila: ver os itens e escolher quais usar
# - Ao pegar um item com o espaço já ocupado: pergunta se equipa ou guarda
# - Com muitos itens, a lista rola (título e botão de fechar ficam sempre à vista)

const GRUPO = "mochila_ui";
const TEMA = preload("res://UI/ui_theme.tres");
const COR_TITULO = Color(0.42, 0, 0);
#Evita que um clique de ataque aperte um botão assim que a tela abre
const ESPERA_DOS_BOTOES = 0.35;
const NOME_DO_TIPO = {"arma": "Arma", "anel": "Anel", "acessorio": "Acessório"};
#Espaço da tela que fica para o título, o botão de fechar e as bordas do painel
const FORA_DA_LISTA = 250.0;

var conteudo: VBoxContainer;
#Onde as linhas são postas: o conteúdo ou a lista que rola
var destino: VBoxContainer;
var rolagem: ScrollContainer;
var equipamentos: Equipamentos;
#Item que espera a resposta de equipar ou guardar ("" = vendo a mochila)
var pendente: String = "";
#A loja já deixa o jogo pausado: nela, fechar a mochila não solta a pausa
var pela_loja: bool = false;

func _ready():
	add_to_group(GRUPO);
	#Na frente da loja (15) e atrás do menu de pausa (20)
	layer = 18;
	process_mode = Node.PROCESS_MODE_ALWAYS;
	visible = false;
	var fundo = ColorRect.new();
	fundo.color = Color(0, 0, 0, 0.55);
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT);
	add_child(fundo);
	var centro = CenterContainer.new();
	centro.theme = TEMA;
	centro.set_anchors_preset(Control.PRESET_FULL_RECT);
	add_child(centro);
	var painel = PanelContainer.new();
	centro.add_child(painel);
	conteudo = VBoxContainer.new();
	conteudo.add_theme_constant_override("separation", 10);
	painel.add_child(conteudo);
	destino = conteudo;

func _process(_delta):
	#O tempo da loja acabou com a mochila aberta
	if visible and pela_loja and not GameManager.na_loja:
		visible = false;

func _unhandled_input(event):
	if visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("mochila"):
			fechar();
			get_viewport().set_input_as_handled();
	elif event.is_action_pressed("mochila"):
		abrir();
		get_viewport().set_input_as_handled();

#region ABRIR E FECHAR
func pode_abrir() -> bool:
	if visible or GameManager.is_game_over: return false
	if not GameManager.player or not is_instance_valid(GameManager.player): return false
	return GameManager.na_loja or not get_tree().paused;

func abrir():
	if not pode_abrir(): return
	mostrar();
	Sfx.play("ui_click");
	montar_mochila();

func perguntar(id: String):
	mostrar();
	pendente = id;
	Sfx.play("item_equip");
	montar_pergunta();

func mostrar():
	equipamentos = GameManager.player.equipamentos;
	pendente = "";
	pela_loja = GameManager.na_loja;
	visible = true;
	get_tree().paused = true;

func fechar():
	#Fechar sem responder guarda o item: nada se perde
	if pendente != "":
		responder(false);
		return
	Sfx.play("ui_click");
	esconder();

func esconder():
	visible = false;
	if pela_loja: return
	get_tree().paused = false;
	#O clique no botão não deve virar um ataque
	Input.action_release("attack_1");

func responder(equipar: bool):
	var id = pendente;
	pendente = "";
	if equipar:
		equipamentos.equipar(id);
	else:
		equipamentos.guardar(id);
	Sfx.play("ui_confirm");
	esconder();
#endregion

#region TELAS
func limpar():
	for node in conteudo.get_children():
		conteudo.remove_child(node);
		node.queue_free();
	destino = conteudo;
	rolagem = null;

#Lista que rola quando não cabe na tela; as linhas seguintes vão para ela
func abrir_lista():
	rolagem = ScrollContainer.new();
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;
	#O foco do teclado/controle leva a lista até o botão
	rolagem.follow_focus = true;
	conteudo.add_child(rolagem);
	destino = VBoxContainer.new();
	destino.add_theme_constant_override("separation", 10);
	destino.size_flags_horizontal = Control.SIZE_EXPAND_FILL;
	rolagem.add_child(destino);

#Fecha a lista: altura de tudo que tem, até o que cabe na tela
func fechar_lista():
	var cabe = get_viewport().get_visible_rect().size.y - FORA_DA_LISTA;
	var altura = destino.get_combined_minimum_size().y;
	rolagem.custom_minimum_size = Vector2(destino.get_combined_minimum_size().x + 16.0, minf(altura, cabe));
	destino = conteudo;

func montar_pergunta():
	limpar();
	var tipo = Equipamentos.DEFINICOES[pendente].tipo;
	titulo("ITEM ENCONTRADO");
	linha_do_item(pendente, "Novo");
	linha_do_item(equipamentos.equipado(tipo), "Em uso");
	var botoes = HBoxContainer.new();
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER;
	botoes.add_theme_constant_override("separation", 16);
	conteudo.add_child(botoes);
	var equipar = botao("Equipar o novo", responder.bind(true));
	var guardar = botao("Guardar na mochila", responder.bind(false));
	guardar.theme_type_variation = &"RedButton";
	for b in [equipar, guardar]:
		b.custom_minimum_size = Vector2(290, 64);
		botoes.add_child(b);
	texto("O item que não for usado fica na mochila.", 16);
	liberar_depois([equipar, guardar]);

func montar_mochila():
	limpar();
	titulo("MOCHILA");
	abrir_lista();
	for tipo in Equipamentos.TIPOS:
		var id = equipamentos.equipado(tipo);
		if id != "":
			linha_do_item(id, "Em uso");
		else:
			texto("%s: espaço vazio" % NOME_DO_TIPO[tipo], 18);
	destino.add_child(HSeparator.new());
	var botoes = [];
	for id in equipamentos.mochila:
		var linha = linha_do_item(id, "Guardado");
		var b = botao("Equipar", trocar.bind(id));
		b.custom_minimum_size = Vector2(150, 52);
		b.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND;
		linha.add_child(b);
		botoes.append(b);
	if equipamentos.mochila.is_empty():
		texto("Nenhum item guardado.", 18);
	fechar_lista();
	var sair = botao("Fechar", fechar);
	sair.custom_minimum_size = Vector2(220, 60);
	sair.size_flags_horizontal = Control.SIZE_SHRINK_CENTER;
	sair.theme_type_variation = &"RedButton";
	conteudo.add_child(sair);
	botoes.append(sair);
	liberar_depois(botoes);

func trocar(id: String):
	equipamentos.equipar(id);
	Sfx.play("item_equip");
	montar_mochila();
#endregion

#region PEÇAS
func titulo(valor: String):
	var label = texto(valor, 34);
	label.add_theme_color_override("font_color", COR_TITULO);

func texto(valor: String, tamanho: int) -> Label:
	var label = Label.new();
	label.text = valor;
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;
	label.add_theme_font_size_override("font_size", tamanho);
	destino.add_child(label);
	return label;

func linha_do_item(id: String, situacao: String) -> HBoxContainer:
	var linha = HBoxContainer.new();
	linha.custom_minimum_size = Vector2(560, 52);
	linha.add_theme_constant_override("separation", 14);
	var icone = TextureRect.new();
	icone.texture = Equipamentos.icone(id);
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED;
	icone.custom_minimum_size = Vector2(48, 48);
	linha.add_child(icone);
	var label = Label.new();
	label.text = "%s: %s\n%s" % [situacao, Equipamentos.nome(id), Equipamentos.DEFINICOES[id].efeito];
	label.add_theme_font_size_override("font_size", 18);
	linha.add_child(label);
	destino.add_child(linha);
	return linha;

func botao(valor: String, acao: Callable) -> Button:
	var b = Button.new();
	b.text = valor;
	b.add_theme_font_size_override("font_size", 22);
	b.pressed.connect(acao);
	return b;

func liberar_depois(botoes: Array):
	for b in botoes: b.disabled = true;
	await get_tree().create_timer(ESPERA_DOS_BOTOES).timeout;
	for b in botoes:
		if is_instance_valid(b): b.disabled = false;
	if visible and is_instance_valid(botoes[0]): botoes[0].grab_focus();
#endregion
