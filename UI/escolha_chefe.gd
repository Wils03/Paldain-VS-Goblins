class_name EscolhaChefe
extends CanvasLayer

#FIM DE FASE: continuar a expedição (loja e próxima fase) ou voltar ao
#acampamento levando todas as sementes achadas, o ouro (menos a taxa de
#retorno) e os equipamentos. Aberta pelo PhaseManager.

signal continuar
signal voltar

const TEMA = preload("res://UI/ui_theme.tres");

func _ready():
	layer = 20;
	process_mode = Node.PROCESS_MODE_ALWAYS;

func abrir(texto_titulo: String, proxima_fase: int, sementes: Dictionary):
	var fundo = ColorRect.new();
	fundo.color = Color(0, 0, 0, 0.55);
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT);
	add_child(fundo);
	var centro = CenterContainer.new();
	centro.set_anchors_preset(Control.PRESET_FULL_RECT);
	centro.theme = TEMA;
	fundo.add_child(centro);
	var painel = PanelContainer.new();
	centro.add_child(painel);
	var caixa = VBoxContainer.new();
	caixa.add_theme_constant_override("separation", 12);
	painel.add_child(caixa);
	var titulo = Label.new();
	titulo.text = texto_titulo;
	titulo.add_theme_font_size_override("font_size", 30);
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;
	caixa.add_child(titulo);
	var achadas = 0;
	for id in sementes: achadas += sementes[id];
	var texto = Label.new();
	var ouro = GameManager.gold_counter;
	var leva = Progresso.ouro_que_volta(ouro);
	texto.text = ("Voltar ao acampamento guarda as %d sementes achadas, os equipamentos e o ouro: %d de ouro, menos a taxa de retorno de %d = %d de ouro.\n" +
		"Continuar abre a loja e segue para a fase %d, mas morrer perde o que achar na fase, todo o ouro e os equipamentos, e gasta uma vida.") % [achadas, ouro, Progresso.TAXA_RETORNO, leva, proxima_fase];
	texto.add_theme_font_size_override("font_size", 18);
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART;
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;
	texto.custom_minimum_size = Vector2(520, 0);
	caixa.add_child(texto);
	var botoes = HBoxContainer.new();
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER;
	botoes.add_theme_constant_override("separation", 16);
	caixa.add_child(botoes);
	var b_voltar = criar_botao("Acampamento", escolher.bind(true));
	var b_continuar = criar_botao("Continuar", escolher.bind(false));
	botoes.add_child(b_voltar);
	botoes.add_child(b_continuar);
	b_voltar.grab_focus.call_deferred();

func criar_botao(texto: String, acao: Callable) -> Button:
	var b = Button.new();
	b.text = texto;
	b.custom_minimum_size = Vector2(220, 56);
	b.pressed.connect(acao);
	b.mouse_entered.connect(Sfx.play.bind("ui_click", -10.0));
	return b;

func escolher(volta: bool):
	Sfx.play("ui_confirm");
	queue_free();
	if volta:
		voltar.emit();
	else:
		continuar.emit();
